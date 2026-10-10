import Foundation
import PhotoAxisCore

/// Deliberately no image, path, title, note or caption fields.
struct PhotoSheetLayout: Codable, Equatable, Sendable {
    var perPage=2
    var landscape=false
    var showsFileNames=false
    init(perPage:Int=2,landscape:Bool=false,showsFileNames:Bool=false) { self.perPage=perPage;self.landscape=landscape;self.showsFileNames=showsFileNames }
    init(_ settings:PhotoSheetSettings) { perPage=settings.perPage;landscape=settings.landscape;showsFileNames=settings.showsFileNames }
    func validate() throws { guard [1,2,4,6].contains(perPage) else { throw DocumentError.invalidValue } }
    func applying(to settings:PhotoSheetSettings) throws -> PhotoSheetSettings {
        try validate();var next=settings;next.perPage=perPage;next.landscape=landscape;next.showsFileNames=showsFileNames;return next
    }
}
struct PhotoSheetPreset: Codable, Equatable, Identifiable, Sendable {
    var id:UUID=UUID()
    var name:String
    var layout:PhotoSheetLayout
    func validate() throws {
        try layout.validate()
        guard !name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty,name.count <= 64,!name.unicodeScalars.contains(where:CharacterSet.controlCharacters.contains) else { throw DocumentError.invalidValue }
    }
}
extension WorkspacePreferences {
    static let sheetPresetsKey="sheet.layoutPresets.v1"
    var sheetPresets:[PhotoSheetPreset] {
        get {
            guard let data=storedData(Self.sheetPresetsKey),data.count <= 32_768,let values=try? JSONDecoder().decode([PhotoSheetPreset].self,from:data),values.count <= 20 else { return [] }
            var ids=Set<UUID>(),names=Set<String>()
            return values.filter { (try? $0.validate()) != nil && ids.insert($0.id).inserted && names.insert($0.name).inserted }
        }
    }
    func saveSheetPresets(_ values:[PhotoSheetPreset]) throws {
        guard values.count <= 20,Set(values.map(\.id)).count == values.count,Set(values.map(\.name)).count == values.count else { throw DocumentError.resourceLimit }
        for value in values { try value.validate() }
        let data=try JSONEncoder().encode(values);guard data.count <= 32_768 else { throw DocumentError.resourceLimit }
        storeData(data,key:Self.sheetPresetsKey)
    }
}
