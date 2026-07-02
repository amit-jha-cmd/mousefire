import MouseFireKit
import SwiftUI

/// Renders the dim scrim and whichever mode is active: the labelled grid (with, at deep
/// levels, a magnifier loupe) or the Smart-mode hint badges. All colours come from the
/// user's `Theme`; high-contrast, bold labels keep it legible over any content.
struct OverlayView: View {
    @ObservedObject var viewModel: OverlayViewModel

    var body: some View {
        let theme = viewModel.model.theme
        ZStack(alignment: .topLeading) {
            Color.black.opacity(theme.dim)

            switch viewModel.model.content {
            case let .grid(cells, isFinalLevel, loupe):
                ForEach(cells) { cell in
                    CellLabel(cell: cell, isFinalLevel: isFinalLevel, theme: theme)
                }
                if let loupe {
                    loupeView(loupe, theme: theme)
                }

            case let .hints(hints):
                ForEach(hints) { hint in
                    HintBadge(hint: hint, theme: theme)
                }

            case .scroll:
                VStack {
                    Spacer()
                    ScrollHUD(theme: theme).padding(.bottom, 64)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .ignoresSafeArea()
    }

    /// The magnifier: the captured region drawn enlarged, with a big, readable 3×3 grid.
    @ViewBuilder
    private func loupeView(_ loupe: LoupeRender, theme: Theme) -> some View {
        Image(decorative: loupe.image, scale: 1)
            .resizable()
            .frame(width: loupe.frame.width, height: loupe.frame.height)
            .border(Color(theme.loupeBorder), width: 2)
            .shadow(color: .black.opacity(0.6), radius: 8)
            .position(x: loupe.frame.midX, y: loupe.frame.midY)

        ForEach(loupe.cells) { cell in
            CellLabel(cell: cell, isFinalLevel: loupe.isFinalLevel, theme: theme)
        }
    }
}

private struct CellLabel: View {
    let cell: RenderCell
    /// When true the next press clicks, so the grid uses the final-level tint.
    let isFinalLevel: Bool
    let theme: Theme

    var body: some View {
        let width = cell.rect.width
        let height = cell.rect.height
        let fontSize = min(max(min(width, height) * 0.4, 11), 34)
        let borderColor = isFinalLevel ? Color(theme.finalLevelTint) : Color(theme.cellBorder)

        ZStack {
            Rectangle()
                .stroke(borderColor, lineWidth: 1)

            Text(cell.label)
                .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(theme.labelText))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, fontSize * 0.3)
                .padding(.vertical, fontSize * 0.08)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color(theme.labelBackground)))
        }
        .frame(width: width, height: height)
        .clipped()
        .position(x: cell.rect.midX, y: cell.rect.midY)
    }
}

/// A Smart-mode hint label anchored on an element; already-typed characters are dimmed.
private struct HintBadge: View {
    let hint: RenderHint
    let theme: Theme

    var body: some View {
        let characters = Array(hint.label.uppercased())
        let matched = min(max(hint.matched, 0), characters.count)
        let typed = String(characters[0 ..< matched])
        let remaining = String(characters[matched...])
        let textColor = Color(theme.hintText)

        (Text(typed).foregroundColor(textColor.opacity(0.4)) + Text(remaining).foregroundColor(textColor))
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .padding(.horizontal, 4)
            .padding(.vertical, 1)
            .background(RoundedRectangle(cornerRadius: 3).fill(Color(theme.hintBackground)))
            .overlay(RoundedRectangle(cornerRadius: 3).stroke(.black.opacity(0.7), lineWidth: 1))
            .fixedSize()
            .shadow(color: .black.opacity(0.7), radius: 1.5)
            .position(x: hint.point.x, y: hint.point.y)
    }
}

/// The scroll-mode heads-up hint, shown at the bottom of the screen (no dim).
private struct ScrollHUD: View {
    let theme: Theme

    var body: some View {
        Text("Scroll   ↑ ↓ ← →   ·   H J K L   ·   Esc")
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(Color(theme.hintText))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Capsule().fill(Color(theme.hintBackground)))
            .shadow(color: .black.opacity(0.4), radius: 6)
    }
}

// `Color(_ rgba:)` lives in RGBAColor+Color.swift (shared with the Preferences window).
