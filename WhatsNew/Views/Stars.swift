import SwiftUI

/// Font Awesome 4.7 icons (Resources/Fonts/FontAwesome.otf).
enum FontAwesome: String {
    case check = "\u{f00c}", minus = "\u{f068}", minusCircle = "\u{f056}"
    case star = "\u{f005}", starOutline = "\u{f006}", starHalf = "\u{f089}"

    func text(_ size: CGFloat) -> Text {
        Text(rawValue).font(.custom("FontAwesome", fixedSize: size))
    }
}

/// Green check, yellow minus or red minus-circle, for under a poster.
struct VerdictIcon: View {
    let verdict: Verdict
    let size: CGFloat

    var body: some View {
        icon.accessibilityLabel(verdict.rawValue)
    }

    private var icon: some View {
        switch verdict {
        case .watch: return FontAwesome.check.text(size).foregroundStyle(Color.green)
        case .maybe: return FontAwesome.minus.text(size).foregroundStyle(Color("Gold"))
        case .skip: return FontAwesome.minusCircle.text(size).foregroundStyle(Color.red)
        }
    }
}

/// All the scores as five stars, with how many ratings are behind them. Nothing if there are no scores.
struct StarRow: View {
    let ratings: Ratings
    let size: CGFloat
    var countBelow = false

    var body: some View {
        if let stars = ratings.stars {
            let layout = countBelow ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 8))
            layout {
                HStack(spacing: size / 8) {
                    ForEach(0..<5, id: \.self) { i in star(filled: stars - Double(i)) }
                }
                .foregroundStyle(Color("Gold"))
                if let count = ratings.countText {
                    Text(count).font(.caption).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(["\(stars.formatted()) out of 5 stars", ratings.countText]
                .compactMap { $0 }.joined(separator: ", "))
        }
    }

    @ViewBuilder
    private func star(filled: Double) -> some View {
        if filled >= 1 {
            FontAwesome.star.text(size)
        } else {
            // star-half is only the left half, so the outline goes behind it.
            ZStack(alignment: .leading) {
                FontAwesome.starOutline.text(size)
                if filled >= 0.5 { FontAwesome.starHalf.text(size) }
            }
        }
    }
}
