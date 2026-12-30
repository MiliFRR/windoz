import SwiftUI
import UIKit

/// Windoz's visual system — clean, dark-first, adaptive for both iPhone and
/// iPadOS. Subtle surface elevation, hairline strokes, and one crisp accent
/// gradient give the launcher a modern console feel without visual clutter.
enum Theme {
    /// Electric cyan-blue primary accent paired with deep indigo.
    static let accent = Color(red: 0.24, green: 0.62, blue: 1.00)
    static let accentWarm = Color(red: 0.56, green: 0.36, blue: 0.98)
    static let accentDeep = Color(red: 0.36, green: 0.32, blue: 0.95)
    static let ok = Color(red: 0.20, green: 0.82, blue: 0.48)
    static let warn = Color(red: 1.00, green: 0.66, blue: 0.12)
    static let bad = Color(red: 1.00, green: 0.30, blue: 0.26)

    static let actionGradient = LinearGradient(
        colors: [accent, accentDeep],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Elevated dark surface tokens and hairline borders.
    static let background = Color(red: 0.05, green: 0.06, blue: 0.09)
    static let cardSurface = Color(red: 0.10, green: 0.12, blue: 0.16)
    static let cardBorder = Color.white.opacity(0.08)

    static let heroGradient = LinearGradient(
        colors: [Color(red: 0.11, green: 0.15, blue: 0.24), Color(red: 0.07, green: 0.08, blue: 0.13)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let tileGradient = LinearGradient(
        colors: [Color(red: 0.14, green: 0.17, blue: 0.24), Color(red: 0.09, green: 0.10, blue: 0.15)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static func healthColor(_ health: EngineHealth) -> Color {
        switch health {
        case .ready: return ok
        case .checking: return warn
        case .unavailable: return bad
        case .unknown: return .secondary
        }
    }

    static func compatibilityColor(_ status: CompatibilityStatus) -> Color {
        switch status {
        case .verified: return ok
        case .playable: return accent
        case .runsPoorly: return warn
        case .unsupported: return bad
        case .unknown: return .secondary
        }
    }
}

/// Adaptive metrics that stay compact in one hand on iPhone and breathe nicely
/// on iPadOS.
enum Metrics {
    static let pagePadding: CGFloat = 16
    static let pageSpacing: CGFloat = 20
    static let cardCorner: CGFloat = 16
    static let tileCorner: CGFloat = 10
    static let maxReadableWidth: CGFloat = 1040
    /// "Continue playing" covers.
    static let heroTileWidth: CGFloat = 130
    static let heroTileHeight: CGFloat = 174
    /// The Home tab's full-width featured card.
    static let featuredHeight: CGFloat = 204
    /// Shelf / grid covers.
    static let shelfTileWidth: CGFloat = 104
    static let shelfTileHeight: CGFloat = 138
    /// The game page's compact header cover.
    static let bannerHeight: CGFloat = 124
}

/// A refined elevated card with a subtle hairline border for crisp separation
/// against the dark console canvas.
struct GlassCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Theme.cardSurface,
                in: RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.cardCorner, style: .continuous)
                    .strokeBorder(Theme.cardBorder, lineWidth: 1))
    }
}

/// The app-wide canvas: deep midnight base with a subtle ambient accent glow
/// at the top corner so cards and cover art lift cleanly off the background.
struct ConsoleBackground: View {
    var body: some View {
        ZStack {
            Theme.background
            RadialGradient(
                colors: [Theme.accent.opacity(0.11), Color.clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 420)
            RadialGradient(
                colors: [Theme.accentDeep.opacity(0.09), Color.clear],
                center: .topTrailing,
                startRadius: 40,
                endRadius: 380)
        }
        .ignoresSafeArea()
    }
}
