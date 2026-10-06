"""Failure-path checks for the test runner's result-bundle reporting."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[2] / 'scripts' / 'check.sh'


class CheckScriptTests(unittest.TestCase):
    def run_fixture(self, root, test_status=0, first_launch_status=0):
        scripts = root / 'scripts'
        scripts.mkdir()
        shutil.copy2(SCRIPT, scripts / 'check.sh')
        (scripts / 'environment.sh').write_text('cd "$CHECK_FIXTURE_ROOT"\n')
        bin_dir = root / 'bin'
        bin_dir.mkdir()
        for name in ['python3', 'plutil']:
            (bin_dir / name).write_text('#!/bin/bash\nexit 0\n')
        (bin_dir / 'xcodebuild').write_text('''#!/bin/bash
if [[ "$1" == "-checkFirstLaunchStatus" ]]; then
  exit "$CHECK_FIRST_LAUNCH_STATUS"
fi
while [[ $# -gt 0 ]]; do
  if [[ "$1" == "-resultBundlePath" ]]; then
    shift
    mkdir -p "$1"
    printf '%s' "$CHECK_TEST_STATUS" > "$1/fixture-status"
  fi
  shift
done
exit "$CHECK_TEST_STATUS"
''')
        for command in bin_dir.iterdir():
            command.chmod(0o755)
        env = dict(os.environ, PATH=str(bin_dir) + os.pathsep + os.environ['PATH'],
                   CHECK_FIXTURE_ROOT=str(root), PHOTOAXIS_BUILD_ROOT=str(root / 'build'),
                   CHECK_TEST_STATUS=str(test_status), CHECK_FIRST_LAUNCH_STATUS=str(first_launch_status))
        return subprocess.run(['/bin/bash', str(scripts / 'check.sh')], env=env,
                              text=True, capture_output=True)

    def test_xctest_pass_and_fail_keep_exit_status_and_bundle_location(self):
        for status in [0, 65]:
            with self.subTest(status=status), tempfile.TemporaryDirectory() as tmp:
                result = self.run_fixture(Path(tmp), test_status=status)
                self.assertEqual(result.returncode, status, result.stderr)
                locations = [line.removeprefix('Test result: ') for line in result.stdout.splitlines()
                             if line.startswith('Test result: ')]
                self.assertEqual(len(locations), 1)
                self.assertEqual((Path(locations[0]) / 'fixture-status').read_text(), str(status))

    def test_first_launch_failure_stops_without_claiming_a_test_bundle(self):
        with tempfile.TemporaryDirectory() as tmp:
            result = self.run_fixture(Path(tmp), first_launch_status=69)
            self.assertEqual(result.returncode, 69)
            self.assertNotIn('Test result:', result.stdout)
            self.assertFalse((Path(tmp) / 'build' / 'test-results').exists())


if __name__ == '__main__':
    unittest.main()
