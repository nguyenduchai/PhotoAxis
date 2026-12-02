#!/usr/bin/env python3
"""Chốt build ViePhoto: cài bản mới vào /Applications, dọn bản cũ, đẩy mã lên GitHub, phát hành DMG.

    python3 scripts/finalize-build.py             # chốt build đầy đủ
    python3 scripts/finalize-build.py --dry-run   # build, ký, đóng DMG và kiểm tra trong thư mục tạm; không cài, không đẩy

Mỗi bước dừng lại nếu không đạt; bản đang dùng chỉ bị thay sau khi bản mới qua kiểm tra.
 1. Cổng: phiên bản/build trong Config/Base.xcconfig; docs/RELEASE_NOTES.md có mục đầu cho đúng
    build này; tag v<phiên bản>-build.<build> chưa dùng cho commit khác; cây Git sạch và đã đẩy;
    project sinh đúng, chuỗi VI/EN đủ.
 2. Build Release bằng scripts/build.sh vào một VIEPHOTO_BUILD_ROOT tạm mới, kiểm chữ ký,
    phiên bản, arm64.
 3. Thay /Applications/ViePhoto.app; bản cũ (và /Applications/PhotoAxis.app nếu còn) vào Thùng rác
    kèm restore-map.json, không giữ bản sao lưu. Bước 2–3 được bỏ qua nếu bản cài đã đúng build
    (chạy lại sau khi bước sau lỗi).
 4. scripts/make-dmg.sh đóng DMG từ đúng bản đã cài, kiểm tra và ghi .sha256.
 5. Gắn tag, đẩy tag, tạo GitHub Release (Latest) kèm DMG và .sha256.
 6. Dọn bản build tạm, DMG tạm, DerivedData của ViePhoto/PhotoAxis.
"""
import argparse
import datetime
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import stat
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True

BASE = Path(__file__).resolve().parents[1]
SCRIPTS = BASE / 'scripts'
APP_NAME = 'ViePhoto.app'
INSTALLED = Path('/Applications') / APP_NAME
LEGACY_INSTALLED = Path('/Applications/PhotoAxis.app')
BUNDLE_IDS = {'local.viephoto.development'}
LEGACY_BUNDLE_IDS = {'local.photoaxis.development'}
REPO = 'nguyenduchai/ViePhoto'
BUILD_ROOTS = Path.home() / 'Library/Developer/ViePhotoBuilds'
XCODE_DERIVED = Path.home() / 'Library/Developer/Xcode/DerivedData'


def load(name, filename):
    spec = importlib.util.spec_from_file_location(name, SCRIPTS / filename)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


pusher = load('push_github', 'push-github.py')


def run(*args, capture=True, env=None):
    result = subprocess.run(args, text=True, capture_output=capture, cwd=BASE, env=env)
    if result.returncode:
        detail = (result.stderr or result.stdout or '').strip() if capture else ''
        raise AssertionError(f'{Path(args[0]).name} lỗi ({result.returncode}): {detail[-2000:]}')
    return result.stdout.strip() if capture else ''


def step(text):
    print(f'\n== {text}', flush=True)


def sha256(path):
    with Path(path).open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def bundle_files(bundle):
    result = {}
    for path in sorted(bundle.rglob('*')):
        name = str(path.relative_to(bundle))
        if path.is_symlink():
            result[name] = {'link': os.readlink(path)}
        elif path.is_file():
            result[name] = {'sha256': sha256(path), 'mode': stat.S_IMODE(path.stat().st_mode)}
    return result


def project_version():
    config = (BASE / 'Config/Base.xcconfig').read_text()
    version = re.search(r'^MARKETING_VERSION = ([\d.]+)$', config, re.M)
    build = re.search(r'^CURRENT_PROJECT_VERSION = (\d+)$', config, re.M)
    assert version and build, 'Không đọc được MARKETING_VERSION/CURRENT_PROJECT_VERSION trong Config/Base.xcconfig'
    return version.group(1), build.group(1)


def bundle_version(app, allowed=BUNDLE_IDS):
    assert not app.is_symlink(), f'Từ chối bundle là symlink: {app}'
    info = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
    assert info.get('CFBundleIdentifier') in allowed, f'Không phải ViePhoto: {app}'
    return info['CFBundleShortVersionString'], info['CFBundleVersion']


def tag_name(version, build):
    return f'v{version}-build.{build}'


def changes_section(version, build):
    """Mục đầu của docs/RELEASE_NOTES.md phải viết cho đúng build đang chốt."""
    text = (BASE / 'docs/RELEASE_NOTES.md').read_text()
    first = text.split('\n---', 1)[0].strip()
    heading, _, body = first.partition('\n')
    assert heading.startswith(f'# ViePhoto {version} ({build})'), (
        f'Mục đầu docs/RELEASE_NOTES.md là “{heading}”; hãy viết mục “# ViePhoto {version} ({build}): …” trước khi chốt')
    return heading.lstrip('# ').strip(), body.strip()


def check_tag(version, build, head):
    tag = tag_name(version, build)
    run('git', 'fetch', '--quiet', '--tags', 'origin')
    existing = subprocess.run(['git', 'rev-parse', '--verify', '--quiet', f'{tag}^{{commit}}'],
                              cwd=BASE, text=True, capture_output=True).stdout.strip()
    assert not existing or existing == head, (
        f'Tag {tag} đã trỏ tới commit {existing[:7]}; tăng CURRENT_PROJECT_VERSION trong Config/Base.xcconfig rồi chốt lại')
    return tag


def quick_checks():
    run(sys.executable, 'scripts/generate-project.py', '--check')
    run(sys.executable, 'scripts/check-localization.py')
    print('PASS project sinh đúng, chuỗi VI/EN đủ')


def build_release(build_root, version, build):
    env = {**os.environ, 'VIEPHOTO_BUILD_ROOT': str(build_root)}
    log = build_root / 'build.log'
    with log.open('w') as stream:
        result = subprocess.run([str(SCRIPTS / 'build.sh'), 'Release'], cwd=BASE, env=env,
                                stdout=stream, stderr=subprocess.STDOUT)
    if result.returncode:
        kept = Path(tempfile.gettempdir()) / f'viephoto-finalize-build{build}.log'
        shutil.copy2(log, kept)
        raise AssertionError(f'Build Release lỗi; xem {kept}')
    product = build_root / 'DerivedData/Build/Products/Release' / APP_NAME
    assert product.is_dir(), f'Không thấy sản phẩm build: {product}'
    staged = build_root / 'staged' / APP_NAME
    staged.parent.mkdir()
    run('ditto', '--noextattr', '--noqtn', str(product), str(staged))
    run('codesign', '--verify', '--deep', '--strict', str(staged))
    assert bundle_version(staged) == (version, build), 'Phiên bản của bản build khác Config/Base.xcconfig'
    archs = run('lipo', '-archs', str(staged / 'Contents/MacOS/ViePhoto')).split()
    assert 'arm64' in archs, f'Thiếu arm64: {archs}'
    print('PASS build Release, chữ ký strict, phiên bản, arm64')
    return staged


def is_running():
    return any(subprocess.run(['pgrep', '-x', name], capture_output=True).returncode == 0
               for name in ('ViePhoto', 'PhotoAxis'))


def trash(path):
    tool = shutil.which('trash')
    if tool:
        run(tool, str(path))
    else:
        shutil.move(str(path), Path.home() / '.Trash' / path.name)


def install(staged, version, build):
    """Thay bản chính thức; bản cũ vào Thùng rác kèm restore-map.json, không giữ bản sao lưu."""
    assert not is_running(), 'ViePhoto đang mở; hãy lưu và thoát ứng dụng rồi chạy lại (không đóng cưỡng bức)'
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
    holder = Path(tempfile.gettempdir()) / f'ViePhoto-replaced-{stamp}'
    restore = []
    for old, allowed in ((INSTALLED, BUNDLE_IDS), (LEGACY_INSTALLED, BUNDLE_IDS | LEGACY_BUNDLE_IDS)):
        if old.exists():
            old_version, old_build = bundle_version(old, allowed)
            holder.mkdir(exist_ok=True)
            shutil.move(str(old), holder / old.name)
            restore.append({'source': old.name, 'restoreTo': str(old), 'version': old_version, 'build': old_build})
    expected = bundle_files(staged)
    try:
        run('ditto', '--noextattr', '--noqtn', str(staged), str(INSTALLED))
        assert bundle_files(INSTALLED) == expected, 'Bản cài khác bản đã build'
        run('codesign', '--verify', '--deep', '--strict', str(INSTALLED))
        assert bundle_version(INSTALLED) == (version, build)
    except BaseException:
        shutil.rmtree(INSTALLED, ignore_errors=True)
        for item in restore:
            shutil.move(str(holder / item['source']), item['restoreTo'])
        shutil.rmtree(holder, ignore_errors=True)
        raise
    if restore:
        (holder / 'restore-map.json').write_text(json.dumps(
            {'replacedBy': f'{version} build {build}', 'at': stamp, 'items': restore},
            ensure_ascii=False, indent=2) + '\n')
        trash(holder)
        old = ', '.join(f"{i['source']} build {i['build']}" for i in restore)
        print(f'PASS {INSTALLED} = build {build}; bản cũ vào Thùng rác: {old} (~/.Trash/{holder.name})')
    else:
        print(f'PASS {INSTALLED} = build {build}')


def make_dmg(app, build_root):
    env = {**os.environ, 'VIEPHOTO_BUILD_ROOT': str(build_root), 'VIEPHOTO_DIST_DIR': str(build_root / 'dist')}
    output = run(str(SCRIPTS / 'make-dmg.sh'), str(app), env=env)
    dmg = Path(re.search(r'^DMG: (.+)$', output, re.M).group(1))
    checksum = Path(f'{dmg}.sha256')
    assert dmg.is_file() and checksum.is_file(), 'make-dmg.sh không tạo DMG/.sha256'
    print(f'PASS DMG {dmg.name} ({dmg.stat().st_size / 1_048_576:.1f} MB): hdiutil verify, chữ ký, số build, lối tắt Applications')
    return dmg, checksum


FIRST_OPEN_VI = """\
1. Kéo ViePhoto vào thư mục Applications.
2. Mở ViePhoto. macOS báo “Không thể xác minh nhà phát triển” → bấm Xong.
3. Mở Cài đặt hệ thống → Quyền riêng tư & Bảo mật, cuộn xuống, bấm “Vẫn mở” cạnh dòng ViePhoto, xác nhận bằng mật khẩu.
   Hoặc chạy trong Terminal:  `xattr -dr com.apple.quarantine /Applications/ViePhoto.app`
4. Từ lần sau mở bình thường."""

FIRST_OPEN_EN = """\
1. Drag ViePhoto into the Applications folder.
2. Open ViePhoto. macOS says it cannot verify the developer → click Done.
3. Open System Settings → Privacy & Security, scroll down, click “Open Anyway” next to ViePhoto and confirm.
   Or run in Terminal:  `xattr -dr com.apple.quarantine /Applications/ViePhoto.app`
4. From then on it opens normally."""


def release_notes(version, build, dmg, digest, changes):
    size = dmg.stat().st_size / 1_048_576
    return f"""## ViePhoto {version} (build {build})

Trình chỉnh ảnh native cho macOS: chỉnh màu, ghép lớp, OCR tiếng Việt, ảnh thẻ, che thông tin; chạy hoàn toàn offline.

**Yêu cầu:** macOS 14 Sonoma trở lên, máy Mac Apple Silicon (M1 trở lên).

### Cài đặt

Tải **{dmg.name}** ({size:.1f} MB), mở rồi kéo ViePhoto vào Applications.

> [!IMPORTANT]
> Ứng dụng được ký ad-hoc, chưa notarize với Apple, nên lần đầu mở macOS sẽ chặn. Cho phép một lần như sau:

{FIRST_OPEN_VI}

### Thay đổi

{changes}

### English

Download **{dmg.name}**, open it and drag ViePhoto into Applications. Requires macOS 14 or later on Apple silicon. The app is ad-hoc signed and not notarized, so macOS blocks the first launch:

{FIRST_OPEN_EN}

### SHA-256

```
{digest}  {dmg.name}
```
"""


def publish(version, build, tag, head, files, notes):
    assert shutil.which('gh'), 'Cần GitHub CLI (gh)'
    if not subprocess.run(['git', 'rev-parse', '--verify', '--quiet', f'refs/tags/{tag}'],
                          cwd=BASE, capture_output=True).returncode == 0:
        run('git', 'tag', '-a', tag, '-m', f'ViePhoto {version} (build {build})', head)
    run('git', 'push', '--quiet', 'origin', f'refs/tags/{tag}')
    exists = subprocess.run(['gh', 'release', 'view', tag, '--repo', REPO], cwd=BASE, capture_output=True).returncode == 0
    if exists:
        run('gh', 'release', 'upload', tag, *map(str, files), '--clobber', '--repo', REPO)
        run('gh', 'release', 'edit', tag, '--notes-file', str(notes), '--latest', '--prerelease=false', '--repo', REPO)
    else:
        run('gh', 'release', 'create', tag, *map(str, files), '--verify-tag', '--latest', '--repo', REPO,
            '--title', f'ViePhoto {version} (build {build})', '--notes-file', str(notes))
    assets = json.loads(run('gh', 'release', 'view', tag, '--repo', REPO, '--json', 'assets,url'))
    names = {asset['name'] for asset in assets['assets']}
    assert {f.name for f in files} <= names, f'Release thiếu tệp: {names}'
    return assets['url']


def clean_build_products():
    """Dọn bản build tạm, DMG và DerivedData của ViePhoto/PhotoAxis (dữ liệu biên dịch, tạo lại được)."""
    removed = []
    targets = [BUILD_ROOTS] + sorted(XCODE_DERIVED.glob('ViePhoto-*')) + sorted(XCODE_DERIVED.glob('PhotoAxis-*'))
    for path in targets:
        if path.exists():
            shutil.rmtree(path)
            removed.append(str(path).replace(str(Path.home()), '~'))
    print('Đã dọn: ' + (', '.join(removed) if removed else 'không còn gì'))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--dry-run', action='store_true',
                        help='Build, ký, đóng DMG và kiểm tra trong thư mục tạm; không cài, không đẩy, không phát hành')
    args = parser.parse_args()

    version, build = project_version()
    step(f'1. Cổng kiểm tra ViePhoto {version} build {build}')
    title, changes = changes_section(version, build)
    print(f'PASS ghi chú phát hành: {title}')
    quick_checks()
    if not args.dry_run:
        pending = pusher.pending_files()
        assert not pending, f'Còn {len(pending)} thay đổi chưa commit ({pending[:3]}); chạy push-github.py trước'
        pusher.sync([])
    head = run('git', 'rev-parse', 'HEAD')
    try:
        tag = check_tag(version, build, head)
        print(f'PASS tag {tag} dùng được cho {head[:7]}')
    except AssertionError as error:
        if not args.dry_run:
            raise
        print(f'CẢNH BÁO (chạy thật sẽ dừng ở đây): {error}')

    with tempfile.TemporaryDirectory(prefix='viephoto-finalize-') as temporary:
        build_root = Path(temporary)
        current = bundle_version(INSTALLED) if INSTALLED.is_dir() else None
        if current == (version, build) and not args.dry_run:
            print(f'Bản cài đã là {version} build {build}; bỏ qua build và cài đặt')
        else:
            step('2. Build Release (thư mục build tạm mới)')
            staged = build_release(build_root, version, build)
            if args.dry_run:
                step('Chạy thử: đóng DMG từ bản build tạm')
                make_dmg(staged, build_root)
                print('Chạy thử xong: không cài, không đẩy, không phát hành. Thư mục build tạm sẽ bị xóa.')
                return
            step('3. Cài vào /Applications')
            install(staged, version, build)
            shutil.rmtree(build_root / 'DerivedData', ignore_errors=True)

        step('4. Đóng DMG từ bản đã cài')
        dmg, checksum = make_dmg(INSTALLED, build_root)
        notes = build_root / 'notes.md'
        notes.write_text(release_notes(version, build, dmg, sha256(dmg), changes))

        step('5. Phát hành lên GitHub Releases')
        url = publish(version, build, tag, head, [dmg, checksum], notes)
        print(f'PASS {url}')

    step('6. Dọn bản build')
    clean_build_products()
    print(f'\nPASS chốt build ViePhoto {version} (build {build})')


if __name__ == '__main__':
    try:
        main()
    except (AssertionError, subprocess.CalledProcessError) as error:
        sys.exit(f'FAIL {error}')
