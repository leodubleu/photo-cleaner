import Photos
import UIKit
import AVFoundation

enum MediaFilter: String, CaseIterable, Identifiable {
    case all = "Tout"
    case photos = "Photos"
    case videos = "Vidéos"

    var id: String { rawValue }

    func matches(_ asset: PHAsset) -> Bool {
        switch self {
        case .all: return true
        case .photos: return asset.mediaType == .image
        case .videos: return asset.mediaType == .video
        }
    }
}

struct MonthGroup: Identifiable, Hashable {
    let id: String          // "2024-05"
    let title: String       // "Mai 2024"
    let assets: [PHAsset]
}

extension PHAsset {
    var isVideo: Bool { mediaType == .video }

    var durationText: String {
        let s = Int(duration.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

@MainActor
final class PhotoLibrary: NSObject, ObservableObject {
    @Published var status: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    @Published var filter: MediaFilter = .all { didSet { regroup() } }
    @Published private(set) var months: [MonthGroup] = []
    @Published private(set) var isLoading = false
    @Published private(set) var trash: [PHAsset] = []
    @Published private(set) var reviewed: Set<String>
    @Published private(set) var deletedCount: Int
    /// Incrémenté à chaque fois que la photothèque change (suppression, ajout, synchro iCloud…).
    @Published private(set) var version = 0

    private var allMonths: [MonthGroup] = []
    private var existing: Set<String> = []
    private var fetchResult: PHFetchResult<PHAsset>?
    private var trashIDs: [String]
    /// Éléments supprimés pendant cette session : on ne les remontre jamais, même si iOS tarde à les retirer.
    private var deletedIDs: Set<String> = []
    private var observing = false

    private let defaults = UserDefaults.standard
    private enum Key {
        static let reviewed = "reviewedAssetIDs"
        static let trash = "trashAssetIDs"
        static let deletedCount = "deletedCount"
    }

    override init() {
        reviewed = Set(UserDefaults.standard.stringArray(forKey: Key.reviewed) ?? [])
        trashIDs = UserDefaults.standard.stringArray(forKey: Key.trash) ?? []
        deletedCount = UserDefaults.standard.integer(forKey: Key.deletedCount)
        super.init()
        if isAuthorized { start() }
    }

    var isAuthorized: Bool { status == .authorized || status == .limited }
    var totalCount: Int { months.reduce(0) { $0 + $1.assets.count } }
    var remainingCount: Int { months.reduce(0) { $0 + remaining(in: $1).count } }

    // MARK: - Chargement

    func requestAccess() {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { s in
            Task { @MainActor in
                self.status = s
                if self.isAuthorized { self.start() }
            }
        }
    }

    private func start() {
        if !observing {
            PHPhotoLibrary.shared().register(self)
            observing = true
        }
        reload()
    }

    func reload() {
        isLoading = true
        let opts = PHFetchOptions()
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        opts.predicate = NSPredicate(format: "mediaType == %d OR mediaType == %d",
                                     PHAssetMediaType.image.rawValue, PHAssetMediaType.video.rawValue)
        apply(PHAsset.fetchAssets(with: opts))
    }

    private func apply(_ result: PHFetchResult<PHAsset>) {
        fetchResult = result
        Task.detached(priority: .userInitiated) {
            let groups = PhotoLibrary.group(result)
            await MainActor.run { self.finishLoad(groups) }
        }
    }

    nonisolated private static func group(_ result: PHFetchResult<PHAsset>) -> [MonthGroup] {
        let keyFmt = DateFormatter()
        keyFmt.dateFormat = "yyyy-MM"
        let titleFmt = DateFormatter()
        titleFmt.locale = Locale(identifier: "fr_FR")
        titleFmt.dateFormat = "LLLL yyyy"

        var dict: [String: [PHAsset]] = [:]
        var order: [String] = []
        result.enumerateObjects { asset, _, _ in
            let key = asset.creationDate.map { keyFmt.string(from: $0) } ?? "sans-date"
            if dict[key] == nil { order.append(key); dict[key] = [] }
            dict[key]!.append(asset)
        }
        return order.map { key in
            let assets = dict[key]!
            let title = assets.first?.creationDate.map { titleFmt.string(from: $0).capitalized } ?? "Sans date"
            return MonthGroup(id: key, title: title, assets: assets)
        }
    }

    private func finishLoad(_ groups: [MonthGroup]) {
        allMonths = groups
        var ids = Set<String>()
        var byID: [String: PHAsset] = [:]
        for g in groups {
            for a in g.assets {
                ids.insert(a.localIdentifier)
                byID[a.localIdentifier] = a
            }
        }
        existing = ids
        // La corbeille ne garde que ce qui existe encore dans la pellicule.
        trashIDs = trashIDs.filter { ids.contains($0) && !deletedIDs.contains($0) }
        trash = trashIDs.compactMap { byID[$0] }
        persistTrash()
        regroup()
        isLoading = false
        version += 1
    }

    private func regroup() {
        let f = filter
        let deleted = deletedIDs
        months = allMonths.compactMap { m in
            let assets = m.assets.filter { f.matches($0) && !deleted.contains($0.localIdentifier) }
            return assets.isEmpty ? nil : MonthGroup(id: m.id, title: m.title, assets: assets)
        }
    }

    // MARK: - Tri

    func month(id: String) -> MonthGroup? { months.first { $0.id == id } }

    func exists(_ asset: PHAsset) -> Bool {
        existing.contains(asset.localIdentifier) && !deletedIDs.contains(asset.localIdentifier)
    }

    func remaining(in month: MonthGroup) -> [PHAsset] {
        let trashed = Set(trashIDs)
        return month.assets.filter { a in
            let id = a.localIdentifier
            return !reviewed.contains(id) && !trashed.contains(id) && exists(a)
        }
    }

    func markKept(_ asset: PHAsset) {
        reviewed.insert(asset.localIdentifier)
        defaults.set(Array(reviewed), forKey: Key.reviewed)
    }

    func markTrash(_ asset: PHAsset) {
        guard !trashIDs.contains(asset.localIdentifier) else { return }
        trashIDs.append(asset.localIdentifier)
        trash.append(asset)
        persistTrash()
    }

    /// Annule une décision (gardée ou mise à la corbeille).
    func undo(_ asset: PHAsset) {
        let id = asset.localIdentifier
        reviewed.remove(id)
        defaults.set(Array(reviewed), forKey: Key.reviewed)
        trashIDs.removeAll { $0 == id }
        trash.removeAll { $0.localIdentifier == id }
        persistTrash()
    }

    func resetProgress() {
        reviewed = []
        defaults.set([String](), forKey: Key.reviewed)
    }

    private func persistTrash() {
        defaults.set(trashIDs, forKey: Key.trash)
    }

    // MARK: - Suppression

    var trashSizeText: String {
        let bytes = trash.reduce(Int64(0)) { sum, asset in
            let resources = PHAssetResource.assetResources(for: asset)
            let res = resources.first { $0.type == .video || $0.type == .fullSizeVideo } ?? resources.first
            let size = (res?.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0
            return sum + size
        }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    /// Supprime le contenu de la corbeille (iOS demande confirmation ; les éléments vont dans « Supprimés récemment »).
    func emptyTrash() async throws {
        let toDelete = trash.filter { exists($0) }
        guard !toDelete.isEmpty else {
            trash.removeAll(); trashIDs.removeAll(); persistTrash()
            return
        }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.deleteAssets(toDelete as NSArray)
        }
        let ids = Set(toDelete.map(\.localIdentifier))
        deletedIDs.formUnion(ids)
        trash.removeAll()
        trashIDs.removeAll()
        persistTrash()
        deletedCount += ids.count
        defaults.set(deletedCount, forKey: Key.deletedCount)
        regroup()
        version += 1
    }
}

// MARK: - Suivi des changements de la photothèque

extension PhotoLibrary: PHPhotoLibraryChangeObserver {
    nonisolated func photoLibraryDidChange(_ changeInstance: PHChange) {
        Task { @MainActor in
            guard let current = self.fetchResult,
                  let details = changeInstance.changeDetails(for: current) else { return }
            self.apply(details.fetchResultAfterChanges)
        }
    }
}
