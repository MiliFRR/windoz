import SwiftUI
import UIKit

/// Home: live engine status strip, featured "Continue playing" card, horizontal
/// shelves, and a compact list of the library. Adapts cleanly between iPhone
/// and iPadOS.
struct HomeView: View {
    @EnvironmentObject private var engine: WindozEngine
    @EnvironmentObject private var library: GameLibrary
    @ObservedObject private var controller = ControllerManager.shared
    @ObservedObject private var jit = JITCoordinator.shared
    @StateObject private var focus = ConsoleFocus()
    @State private var selection: InstalledGame?

    private var continueGames: [InstalledGame] { library.continuePlaying }
    private var recentGames: [InstalledGame] { library.recentlyAdded }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                statusStrip
                if library.games.isEmpty {
                    emptyState
                } else {
                    if let game = continueGames.first {
                        featured(game)
                    }
                    let rest = Array(continueGames.dropFirst())
                    if !rest.isEmpty {
                        shelf(title: "Recently played", games: rest,
                              width: Metrics.shelfTileWidth, height: Metrics.shelfTileHeight)
                    }
                    if !recentGames.isEmpty {
                        shelf(title: "Recently added", games: recentGames,
                              width: Metrics.shelfTileWidth, height: Metrics.shelfTileHeight)
                    }
                    allGames
                }
            }
            .padding(.horizontal, Metrics.pagePadding)
            .padding(.vertical, 10)
            .frame(maxWidth: Metrics.maxReadableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(ConsoleBackground())
        .navigationTitle("Home")
        .navigationDestination(item: $selection) { game in
            GameDetailView(gameID: game.id)
        }
        .onAppear {
            focus.count = continueGames.count
            controller.onButton = handle
        }
        .onDisappear { controller.onButton = nil }
        .onChange(of: continueGames.count) { _, newValue in
            focus.count = newValue
            focus.reset()
        }
    }

    // MARK: - Status Strip

    private var statusStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button { jit.showSetup = true } label: {
                    StatusPill(
                        title: jitPillTitle,
                        tint: Theme.healthColor(engine.status.jit))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("JIT status: \(jitPillTitle)")

                StatusPill(
                    title: library.games.count == 1 ? "1 game" : "\(library.games.count) games",
                    systemImage: "square.grid.2x2.fill",
                    tint: Theme.accent)

                if let pad = controller.connectedName {
                    StatusPill(
                        title: pad,
                        systemImage: "gamecontroller.fill",
                        tint: Theme.ok)
                }

                StatusPill(
                    title: "Madeira Engine",
                    systemImage: "cpu.fill",
                    tint: Theme.accentWarm)
            }
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
    }

    private var jitPillTitle: String {
        switch engine.status.jit {
        case .ready: return "JIT Ready"
        case .checking: return "Checking JIT…"
        case .unavailable: return "JIT Off"
        case .unknown: return "JIT"
        }
    }

    // MARK: - Shelves

    /// The top card: the game played most recently, drawn full-width with its
    /// hero art, status pills, and one clear play affordance.
    private func featured(_ game: InstalledGame) -> some View {
        Button { open(game) } label: {
            ZStack {
                HeroArtView(path: game.heroArtPath ?? game.coverArtPath)
                    .frame(maxWidth: .infinity)
                    .frame(height: Metrics.featuredHeight)
                    .clipped()
                LinearGradient(
                    colors: [Color.black.opacity(0.18), Color.black.opacity(0.08), Color.black.opacity(0.84)],
                    startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading) {
                    HStack(spacing: 8) {
                        Badge(text: "Continue", systemImage: "sparkles", tint: .white)
                        Badge(text: game.compatibility.title, tint: Theme.compatibilityColor(game.compatibility))
                        Spacer()
                    }
                    Spacer()
                    HStack(alignment: .bottom, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(game.title)
                                .font(.title2.weight(.bold))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                            Text(featuredSubtitle(game))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.white.opacity(0.82))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.caption.weight(.bold))
                            Text("Play")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .background(Capsule().fill(Theme.actionGradient))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        .shadow(color: Theme.accentDeep.opacity(0.45), radius: 8, y: 3)
                    }
                }
                .padding(16)
            }
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.featuredHeight)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous)
                    .strokeBorder(
                        isFocused(game) ? Theme.accent : Color.white.opacity(0.12),
                        lineWidth: isFocused(game) ? 2 : 1))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Continue playing \(game.title)")
    }

    private func featuredSubtitle(_ game: InstalledGame) -> String {
        var parts: [String] = []
        if let last = game.lastPlayedAt { parts.append("Played \(Self.relativeText(last))") }
        if game.playtimeSeconds > 0 { parts.append(game.playtimeSeconds.playtimeDescription) }
        if let store = StoreID(rawValue: game.storeID) { parts.append(store.title) }
        return parts.joined(separator: " · ")
    }

    private func shelf(title: String, games: [InstalledGame], width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: title, detail: "\(games.count)")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(games) { game in
                        Button { open(game) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                CoverArtView(title: game.title, imagePath: game.coverArtPath,
                                             corner: Metrics.tileCorner)
                                    .frame(width: width, height: height)
                                    .overlay {
                                        if isFocused(game) {
                                            RoundedRectangle(cornerRadius: Metrics.tileCorner, style: .continuous)
                                                .strokeBorder(Theme.accent, lineWidth: 2)
                                        }
                                    }
                                Text(game.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .frame(width: width, alignment: .leading)
                                if let last = game.lastPlayedAt {
                                    Text(Self.relativeText(last))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(width: width, alignment: .leading)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(game.title), \(game.compatibility.title)")
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabled()
        }
    }

    /// The rest of the library as a compact elevated list.
    private var allGames: some View {
        let shown = Array(library.games.prefix(8))
        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "All games",
                          detail: library.games.count > shown.count
                            ? "\(shown.count) of \(library.games.count)"
                            : "\(library.games.count)")
            VStack(spacing: 0) {
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, game in
                    Button { open(game) } label: { row(game) }
                        .buttonStyle(.plain)
                    if index < shown.count - 1 {
                        Divider().padding(.leading, 58)
                    }
                }
            }
            .padding(.horizontal, 14)
            .background(Theme.cardSurface,
                        in: RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous)
                    .strokeBorder(Theme.cardBorder, lineWidth: 1))
            if library.games.count > shown.count {
                Text("Showing \(shown.count) of \(library.games.count). Open the Library tab to browse all.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func row(_ game: InstalledGame) -> some View {
        HStack(spacing: 12) {
            CoverArtView(title: game.title, imagePath: game.coverArtPath, corner: 7)
                .frame(width: 44, height: 58)
            VStack(alignment: .leading, spacing: 3) {
                Text(game.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Circle()
                        .fill(Theme.compatibilityColor(game.compatibility))
                        .frame(width: 6, height: 6)
                    Text(game.lastPlayedAt.map { "Played \(Self.relativeText($0))" } ?? game.compatibility.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }

    private var emptyState: some View {
        GlassCard(padding: 24) {
            VStack(spacing: 14) {
                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Theme.actionGradient)
                Text("Your Windows library starts here")
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                Text("Import a DRM-free game folder or .exe from Files, or connect Steam or Epic in the Library tab.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text("Powered by Madeira · Wine ARM64EC · FEX-Emu · DXMT")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.top, 18)
    }

    // MARK: - Helpers

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    private static func relativeText(_ date: Date) -> String {
        relativeFormatter.localizedString(for: date, relativeTo: Date())
    }

    private func isFocused(_ game: InstalledGame) -> Bool {
        guard controller.connectedName != nil, continueGames.indices.contains(focus.index) else { return false }
        return continueGames[focus.index].id == game.id
    }

    // MARK: - Controller

    private func handle(_ button: ConsoleButton) {
        if selection != nil {
            if case .back = button { selection = nil }
            return
        }
        switch button {
        case .left: focus.move(-1)
        case .right: focus.move(1)
        case .select:
            if continueGames.indices.contains(focus.index) { open(continueGames[focus.index]) }
        default: break
        }
    }

    /// One push per tap: a second tap while the first push is animating could
    /// stack another game page on top of it.
    private func open(_ game: InstalledGame) {
        guard selection == nil else { return }
        selection = game
    }
}
