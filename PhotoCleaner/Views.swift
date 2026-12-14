import SwiftUI
import Photos
import AVFoundation

// MARK: - Racine

struct RootView: View {
    @EnvironmentObject var lib: PhotoLibrary

    var body: some View {
        switch lib.status {
        case .authorized, .limited:
            HomeView()
        case .notDetermined:
            WelcomeView()
        default:
            DeniedView()
        }
    }
}

struct WelcomeView: View {
    @EnvironmentObject var lib: PhotoLibrary

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "sparkles.rectangle.stack.fill")
                .font(.system(size: 80))
                .foregroundStyle(.tint)
            Text("Photo Cleaner").font(.largeTitle.bold())
            Text("Fais le tri dans tes photos et vidéos, mois par mois.\nGlisse à droite pour garder, à gauche pour supprimer.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                lib.requestAccess()
            } label: {
                Text("Autoriser l'accès aux photos").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(32)
    }
}

struct DeniedView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.fill").font(.system(size: 56)).foregroundStyle(.secondary)
            Text("Accès aux photos refusé").font(.title2.bold())
            Text("Autorise l'accès complet dans Réglages pour pouvoir trier tes photos.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Ouvrir Réglages") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }
}

// MARK: - Accueil

struct HomeView: View {
    @EnvironmentObject var lib: PhotoLibrary
    @State private var showTrash = false
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Afficher", selection: $lib.filter) {
                        ForEach(MediaFilter.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        stat("\(lib.totalCount)", "éléments")
                        Divider()
                        stat("\(lib.remainingCount)", "à trier")
                        Divider()
                        stat("\(lib.deletedCount)", "supprimées")
                    }
                    .padding(.vertical, 6)
                }
                Section("Par mois") {
                    ForEach(lib.months) { month in
                        NavigationLink(value: month.id) {
                            MonthRow(month: month)
                        }
                    }
                }
            }
            .navigationTitle("Photo Cleaner")
            .navigationDestination(for: String.self) { SwipeView(monthID: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("Recharger la pellicule", systemImage: "arrow.clockwise") { lib.reload() }
                        Button("Recommencer le tri à zéro", systemImage: "arrow.counterclockwise", role: .destructive) {
                            confirmReset = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    TrashButton { showTrash = true }
                }
            }
            .overlay {
                if lib.isLoading && lib.months.isEmpty {
                    ProgressView("Chargement des photos…")
                } else if !lib.isLoading && lib.months.isEmpty {
                    ContentUnavailableView("Rien à afficher", systemImage: "photo.on.rectangle")
                }
            }
            .refreshable { lib.reload() }
            .sheet(isPresented: $showTrash) { TrashView() }
            .confirmationDialog("Toutes les photos déjà gardées seront de nouveau proposées.", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Recommencer", role: .destructive) { lib.resetProgress() }
            }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.bold()).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TrashButton: View {
    @EnvironmentObject var lib: PhotoLibrary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "trash")
                if !lib.trash.isEmpty {
                    Text("\(lib.trash.count)").monospacedDigit()
                }
            }
            .foregroundStyle(lib.trash.isEmpty ? Color.accentColor : Color.red)
        }
    }
}

struct MonthRow: View {
    @EnvironmentObject var lib: PhotoLibrary
    let month: MonthGroup

    var body: some View {
        let remaining = lib.remaining(in: month).count
        let total = month.assets.count
        HStack(spacing: 12) {
            AssetImage(asset: month.assets[0], targetSize: CGSize(width: 60, height: 60))
                .frame(width: 60, height: 60)
                .overlay(alignment: .bottomTrailing) { VideoBadge(asset: month.assets[0], compact: true) }
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(month.title).font(.headline)
                Text(remaining == 0 ? "Terminé ✓" : "\(remaining) à trier sur \(total)")
                    .font(.subheadline)
                    .foregroundStyle(remaining == 0 ? Color.green : Color.secondary)
                ProgressView(value: Double(total - remaining), total: Double(max(total, 1)))
                    .tint(remaining == 0 ? .green : .accentColor)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Tri par swipe

struct SwipeView: View {
    @EnvironmentObject var lib: PhotoLibrary
    let monthID: String

    @State private var queue: [PHAsset] = []
    @State private var history: [(asset: PHAsset, kept: Bool)] = []
    @State private var offset: CGSize = .zero
    @State private var isAnimating = false
    @State private var loaded = false
    @State private var showTrash = false

    private let threshold: CGFloat = 110

    var body: some View {
        VStack(spacing: 16) {
            Text(queue.isEmpty ? " " : "\(queue.count) restante\(queue.count > 1 ? "s" : "")")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ZStack {
                if queue.isEmpty {
                    doneView
                } else {
                    ForEach(Array(Array(queue.prefix(2).enumerated()).reversed()), id: \.element.localIdentifier) { index, asset in
                        card(asset, isTop: index == 0)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal)

            HStack(spacing: 32) {
                roundButton("xmark", color: .red, size: 68) { decide(keep: false) }
                    .disabled(queue.isEmpty)
                roundButton("arrow.uturn.backward", color: .gray, size: 52) { undo() }
                    .disabled(history.isEmpty)
                roundButton("heart.fill", color: .green, size: 68) { decide(keep: true) }
                    .disabled(queue.isEmpty)
            }
            .padding(.bottom, 12)
        }
        .navigationTitle(lib.month(id: monthID)?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                TrashButton { showTrash = true }
            }
        }
        .sheet(isPresented: $showTrash) { TrashView() }
        .onAppear {
            if !loaded {
                queue = lib.month(id: monthID).map { lib.remaining(in: $0) } ?? []
                loaded = true
            }
        }
        .onChange(of: lib.version) {
            // La photothèque a changé : on retire tout ce qui n'existe plus.
            queue.removeAll { !lib.exists($0) }
            history.removeAll { !lib.exists($0.asset) }
        }
    }

    private var doneView: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.green)
            Text("Mois terminé !").font(.title2.bold())
            if !lib.trash.isEmpty {
                Button {
                    showTrash = true
                } label: {
                    Label("Vider la corbeille (\(lib.trash.count))", systemImage: "trash")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
        }
    }

    private func card(_ asset: PHAsset, isTop: Bool) -> some View {
        let progress = min(abs(offset.width) / threshold, 1)
        return ZStack {
            Color.black
            if asset.isVideo {
                VideoCardContent(asset: asset, isActive: isTop)
            } else {
                AssetImage(asset: asset, targetSize: CGSize(width: 600, height: 900), contentMode: .fit, background: .black)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .topLeading) {
            stamp("GARDER", .green)
                .opacity(isTop && offset.width > 0 ? progress : 0)
                .rotationEffect(.degrees(-12))
                .padding(28)
        }
        .overlay(alignment: .topTrailing) {
            stamp("SUPPRIMER", .red)
                .opacity(isTop && offset.width < 0 ? progress : 0)
                .rotationEffect(.degrees(12))
                .padding(28)
        }
        .overlay(alignment: .bottomLeading) {
            HStack(spacing: 6) {
                if asset.isVideo {
                    Label(asset.durationText, systemImage: "video.fill")
                }
                if let date = asset.creationDate {
                    Text(date.formatted(date: .abbreviated, time: .shortened))
                }
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
            .padding(14)
        }
        .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        .scaleEffect(isTop ? 1 : 0.94)
        .offset(isTop ? offset : .zero)
        .rotationEffect(.degrees(isTop ? Double(offset.width / 22) : 0))
        .allowsHitTesting(isTop)
        .gesture(
            DragGesture()
                .onChanged { value in
                    guard !isAnimating else { return }
                    offset = value.translation
                }
                .onEnded { value in
                    guard !isAnimating else { return }
                    if value.translation.width > threshold {
                        decide(keep: true)
                    } else if value.translation.width < -threshold {
                        decide(keep: false)
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { offset = .zero }
                    }
                }
        )
    }

    private func stamp(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.title.weight(.heavy))
            .foregroundStyle(color)
            .padding(.horizontal, 12).padding(.vertical, 4)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(color, lineWidth: 4))
    }

    private func roundButton(_ icon: String, color: Color, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(color)
                .frame(width: size, height: size)
                .background(Circle().fill(Color(.secondarySystemBackground)))
                .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
    }

    private func decide(keep: Bool) {
        guard !isAnimating, let asset = queue.first else { return }
        isAnimating = true
        UIImpactFeedbackGenerator(style: keep ? .light : .medium).impactOccurred()
        withAnimation(.easeIn(duration: 0.2)) {
            offset = CGSize(width: keep ? 700 : -700, height: offset.height + 40)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            if keep { lib.markKept(asset) } else { lib.markTrash(asset) }
            history.append((asset, keep))
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                queue.removeFirst()
                offset = .zero
            }
            isAnimating = false
        }
    }

    private func undo() {
        guard !isAnimating, let last = history.popLast() else { return }
        lib.undo(last.asset)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            queue.insert(last.asset, at: 0)
        }
    }
}

// MARK: - Corbeille

struct TrashView: View {
    @EnvironmentObject var lib: PhotoLibrary
    @Environment(\.dismiss) private var dismiss
    @State private var deleting = false
    @State private var errorMessage: String?

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 3)]

    var body: some View {
        NavigationStack {
            Group {
                if lib.trash.isEmpty {
                    ContentUnavailableView("Corbeille vide", systemImage: "trash",
                                           description: Text("Les photos et vidéos que tu glisses à gauche arrivent ici."))
                } else {
                    ScrollView {
                        Text("Touche un élément pour le récupérer.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.top, 8)
                        LazyVGrid(columns: columns, spacing: 3) {
                            ForEach(lib.trash, id: \.localIdentifier) { asset in
                                Color.clear
                                    .aspectRatio(1, contentMode: .fit)
                                    .overlay(AssetImage(asset: asset, targetSize: CGSize(width: 130, height: 130)))
                                    .overlay(alignment: .bottomTrailing) { VideoBadge(asset: asset, compact: false) }
                                    .clipped()
                                    .contentShape(Rectangle())
                                    .onTapGesture { withAnimation { lib.undo(asset) } }
                            }
                        }
                        .padding(3)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !lib.trash.isEmpty {
                    Button {
                        Task { await delete() }
                    } label: {
                        Group {
                            if deleting {
                                ProgressView().tint(.white)
                            } else {
                                Text("Supprimer \(lib.trash.count) élément\(lib.trash.count > 1 ? "s" : "") · \(lib.trashSizeText)")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .controlSize(.large)
                    .disabled(deleting)
                    .padding()
                    .background(.bar)
                }
            }
            .navigationTitle("Corbeille")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("OK") { dismiss() }
                }
            }
            .alert("Suppression impossible",
                   isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func delete() async {
        deleting = true
        defer { deleting = false }
        do {
            try await lib.emptyTrash()
        } catch {
            let ns = error as NSError
            // 3072 = l'utilisateur a annulé la confirmation iOS
            if !(ns.domain == PHPhotosErrorDomain && ns.code == 3072) {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Image d'une photo

struct AssetImage: View {
    let asset: PHAsset
    let targetSize: CGSize
    var contentMode: ContentMode = .fill
    var background: Color = Color(.secondarySystemBackground)

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            background
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                ProgressView()
            }
        }
        .task(id: asset.localIdentifier) {
            image = nil
            let options = PHImageRequestOptions()
            options.deliveryMode = .opportunistic
            options.isNetworkAccessAllowed = true
            options.resizeMode = .fast
            let scale = UIScreen.main.scale
            let size = CGSize(width: targetSize.width * scale, height: targetSize.height * scale)
            PHImageManager.default().requestImage(for: asset, targetSize: size,
                                                  contentMode: contentMode == .fill ? .aspectFill : .aspectFit,
                                                  options: options) { img, _ in
                if let img {
                    DispatchQueue.main.async { self.image = img }
                }
            }
        }
    }
}

// MARK: - Vidéos

/// Petit badge « ▶︎ 0:34 » sur les miniatures de vidéos.
struct VideoBadge: View {
    let asset: PHAsset
    let compact: Bool

    var body: some View {
        if asset.isVideo {
            HStack(spacing: 2) {
                Image(systemName: "play.fill")
                if !compact { Text(asset.durationText) }
            }
            .font(.system(size: compact ? 9 : 11, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 5).padding(.vertical, 3)
            .background(.black.opacity(0.55), in: Capsule())
            .padding(4)
        }
    }
}

/// Vidéo lue en boucle dans la carte (sans son par défaut).
struct VideoCardContent: View {
    let asset: PHAsset
    let isActive: Bool

    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var muted = true

    var body: some View {
        ZStack {
            AssetImage(asset: asset, targetSize: CGSize(width: 600, height: 900), contentMode: .fit, background: .black)
            if let player {
                PlayerLayerView(player: player)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if isActive {
                Button {
                    muted.toggle()
                    player?.isMuted = muted
                    if !muted {
                        try? AVAudioSession.sharedInstance().setCategory(.playback)
                        try? AVAudioSession.sharedInstance().setActive(true)
                    }
                } label: {
                    Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .padding(14)
            }
        }
        .task(id: isActive) {
            if isActive {
                if player == nil, let item = await Self.playerItem(for: asset) {
                    let qp = AVQueuePlayer()
                    qp.isMuted = muted
                    looper = AVPlayerLooper(player: qp, templateItem: item)
                    player = qp
                }
                player?.play()
            } else {
                player?.pause()
            }
        }
        .onDisappear { player?.pause() }
    }

    static func playerItem(for asset: PHAsset) async -> AVPlayerItem? {
        await withCheckedContinuation { cont in
            let options = PHVideoRequestOptions()
            options.isNetworkAccessAllowed = true
            options.deliveryMode = .automatic
            PHImageManager.default().requestPlayerItem(forVideo: asset, options: options) { item, _ in
                cont.resume(returning: item)
            }
        }
    }
}

struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ view: PlayerUIView, context: Context) {
        if view.playerLayer.player !== player { view.playerLayer.player = player }
    }
}

final class PlayerUIView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}
