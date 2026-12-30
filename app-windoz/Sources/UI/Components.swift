import SwiftUI
import UIKit

/// Cover art for a game. Falls back to a gradient tile with a subtle
/// controller watermark and title initials so missing art still feels finished.
///
/// The image is decoded off the main thread through `CoverArtCache` (idle-heat
/// fix): re-rendering the shelf no longer re-reads every tile from disk.
struct CoverArtView: View {
    let title: String
    var imagePath: String?
    var corner: CGFloat = Metrics.tileCorner
    /// Longest-edge decode bound. Tiles are ~124 pt wide at 3x, so 512 px is
    /// already above their rendered size; decoding at 1024 wasted memory and
    /// jetsam headroom for no visible gain.
    var maxPixel: CGFloat = 512

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Theme.tileGradient
                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 30, weight: .regular))
                    .foregroundStyle(.white.opacity(0.08))
                    .offset(y: 12)
                Text(initials)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
        .shadow(color: .black.opacity(0.28), radius: 6, y: 3)
        .task(id: imagePath) {
            guard let imagePath, !imagePath.isEmpty else {
                image = nil
                return
            }
            image = await CoverArtCache.image(at: imagePath, maxPixel: maxPixel)
        }
    }

    private var initials: String {
        let words = title.split(separator: " ").prefix(2)
        return words.compactMap { $0.first }.map(String.init).joined().uppercased()
    }
}

/// A store's icon: a rounded monogram tile drawn in code — letters and
/// gradients only, no vendor asset files anywhere. The letter is the store's
/// own initial(s); the colours are Windoz's.
struct StoreIcon: View {
    let id: StoreID
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .fill(LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            Text(monogram)
                .font(.system(size: size * (monogram.count > 1 ? 0.34 : 0.44),
                              weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(id.title)
    }

    private var monogram: String {
        switch id {
        case .local: return "L"
        case .steam: return "S"
        case .epic: return "E"
        case .gog: return "G"
        case .rockstar: return "R"
        case .ea: return "EA"
        }
    }

    private var palette: [Color] {
        switch id {
        case .local:
            return [Color(red: 0.32, green: 0.38, blue: 0.48), Color(red: 0.16, green: 0.19, blue: 0.26)]
        case .steam:
            return [Color(red: 0.16, green: 0.40, blue: 0.64), Color(red: 0.05, green: 0.14, blue: 0.28)]
        case .epic:
            return [Color(red: 0.25, green: 0.25, blue: 0.30), Color(red: 0.08, green: 0.08, blue: 0.10)]
        case .gog:
            return [Color(red: 0.48, green: 0.30, blue: 0.78), Color(red: 0.20, green: 0.10, blue: 0.38)]
        case .rockstar:
            return [Color(red: 0.90, green: 0.58, blue: 0.16), Color(red: 0.42, green: 0.22, blue: 0.05)]
        case .ea:
            return [Color(red: 0.82, green: 0.20, blue: 0.24), Color(red: 0.34, green: 0.06, blue: 0.09)]
        }
    }
}

/// A small badge (store, anti-cheat, compatibility).
struct Badge: View {
    let text: String
    var systemImage: String?
    var tint: Color = .white

    var body: some View {
        HStack(spacing: 3) {
            if let systemImage { Image(systemName: systemImage).font(.caption2.weight(.semibold)) }
            Text(text).font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3.5)
        .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(tint.opacity(0.24), lineWidth: 0.75))
        .foregroundStyle(tint)
    }
}

/// A compact pill showing live engine/status info at the top of Home.
struct StatusPill: View {
    let title: String
    var systemImage: String?
    var tint: Color = Theme.accent

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
            } else {
                Circle()
                    .fill(tint)
                    .frame(width: 7, height: 7)
            }
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(Theme.cardSurface, in: Capsule())
        .overlay(Capsule().strokeBorder(tint.opacity(0.28), lineWidth: 1))
    }
}

struct HealthDot: View {
    let health: EngineHealth
    var body: some View {
        Circle()
            .fill(Theme.healthColor(health))
            .frame(width: 8, height: 8)
    }
}

/// The app's primary action: filled gradient button with a crisp highlight rim.
struct PrimaryButton: View {
    let title: String
    var systemImage: String = "play.fill"
    var busy: Bool = false
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if busy {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: systemImage)
                }
                Text(title).font(.headline)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(
                RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous)
                    .fill(Theme.actionGradient))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
            .shadow(color: Theme.accentDeep.opacity(0.32), radius: 10, y: 4)
            .opacity(enabled && !busy ? 1 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(!enabled || busy)
        .accessibilityLabel(title)
    }
}

/// A small selectable pill, used for the Library's filter row.
struct Chip: View {
    let title: String
    var count: Int? = nil
    var selected: Bool

    var body: some View {
        HStack(spacing: 5) {
            Text(title)
                .font(.footnote.weight(.semibold))
            if let count {
                Text("\(count)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(selected ? Theme.accent : .secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            Capsule().fill(selected
                ? Theme.accent.opacity(0.20)
                : Theme.cardSurface))
        .overlay(
            Capsule().strokeBorder(selected ? Theme.accent.opacity(0.55) : Theme.cardBorder, lineWidth: 1))
        .foregroundStyle(selected ? Theme.accent : .primary)
    }
}

/// A section title with an optional muted count or caption on the trailing side.
struct SectionHeader: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            if let detail {
                Text(detail)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A labelled value row used in Settings and the game page.
struct InfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = .secondary

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.primary)
            Spacer(minLength: 12)
            Text(value)
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 6)
        .overlay(Divider(), alignment: .bottom)
    }
}

/// A compatibility / anti-cheat summary line with the right colour.
struct StatusLine: View {
    let health: EngineHealth
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            HealthDot(health: health)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
    }
}

/// The game page's hero art, decoded off the main thread through the same
/// cache the tiles use, so opening a page never blocks on disk I/O.
struct HeroArtView: View {
    let path: String?

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Theme.heroGradient
                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(.white.opacity(0.08))
            }
        }
        .task(id: path) {
            guard let path, !path.isEmpty else {
                image = nil
                return
            }
            image = await CoverArtCache.image(at: path, maxPixel: 1280)
        }
    }
}

/// The launch checklist's colours, in the app's theme. The model
/// (`LaunchStep`) stays SwiftUI-free; the mapping lives here.
extension LaunchStep {
    var symbol: String {
        switch state {
        case .pending: return "circle"
        case .running: return "arrow.triangle.2.circlepath"
        case .done: return "checkmark.circle.fill"
        case .failed: return "xmark.octagon.fill"
        case .skipped: return "minus.circle"
        }
    }

    var tint: Color {
        switch state {
        case .pending: return .secondary
        case .running: return Theme.accent
        case .done: return Theme.ok
        case .failed: return Theme.bad
        case .skipped: return .secondary
        }
    }
}
