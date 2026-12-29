import SwiftUI

struct VisitRow: View {
    let visit: Visit
    var showsDay = true

    var body: some View {
        HStack(spacing: 14) {
            Photo(path: visit.thumbnail)
                .frame(width: 56, height: 56)
                .clipShape(.rect(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(visit.name)
                    .font(.headline)
                Group {
                    if showsDay {
                        Text(visit.capturedAt, format: .relative(presentation: .named))
                    } else {
                        Text(visit.capturedAt, format: .dateTime.hour().minute())
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if visit.favorite {
                Image(systemName: "heart.fill")
                    .foregroundStyle(.pink)
                    .accessibilityLabel("Favorite")
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
