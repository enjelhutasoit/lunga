import Foundation

enum AnimalIdentityValidation {
    static func normalizedTag(_ value: String?) -> String? {
        guard let tag = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !tag.isEmpty else { return nil }
        return tag
    }

    static func validParentTags(animalTag: String, sireTag: String?, damTag: String?) -> Bool {
        guard let animal = normalizedTag(animalTag) else { return false }
        let sire = normalizedTag(sireTag)
        let dam = normalizedTag(damTag)
        if let sire, sire.caseInsensitiveCompare(animal) == .orderedSame { return false }
        if let dam, dam.caseInsensitiveCompare(animal) == .orderedSame { return false }
        if let sire, let dam, sire.caseInsensitiveCompare(dam) == .orderedSame { return false }
        return true
    }
}
