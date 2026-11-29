// The start screen: what the game is, and the journeys to choose from.
import SwiftUI
import ViaggiKit

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        (Text("Viag").foregroundStyle(Palette.ink) + Text("gi").foregroundStyle(Palette.accent))
                            .font(.system(size: 46, weight: .regular, design: .serif))
                        Text("THE GREAT RACE").font(.caption.weight(.bold)).tracking(3).foregroundStyle(Palette.ink2)
                    }
                    Text("A race against the clock and your wallet. You are handed a list of cities, a deadline and a budget. Get your passport stamped in every city and make it home in time.")
                        .font(.body).foregroundStyle(Palette.ink)

                    Button { model.start(model.training) } label: {
                        Label("Start with a training flight", systemImage: "graduationcap")
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)

                    section("By air", "Fly between more than 50 cities on real airline routes.", pack: "air")
                    section("Rail and sail", "Trains, sleepers and ferries only, across borders or within one country.", pack: "rail")

                    Text("Flight routes: which airline flies where comes from Wikipedia's airport pages (\(model.region.airRoutesDate)), licensed CC BY-SA 4.0. Times, flight numbers and fares are generated for the game.")
                        .font(.caption2).foregroundStyle(Palette.ink2)
                }
                .padding(20)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(Palette.paper)
        }
    }

    private func section(_ title: String, _ note: String, pack: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.title3.weight(.semibold))
            Text(note).font(.footnote).foregroundStyle(Palette.ink2)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 10)], spacing: 10) {
                ForEach(model.journeys.filter { $0.pack == pack }) { ch in
                    JourneyCard(challenge: ch)
                }
            }
        }
    }
}

struct JourneyCard: View {
    @Environment(AppModel.self) private var model
    let challenge: Challenge

    var body: some View {
        Button { model.start(challenge) } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(challenge.name).font(.headline).foregroundStyle(Palette.ink)
                    Spacer()
                    Text(challenge.level.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(Palette.accent)
                }
                Text(challenge.blurb).font(.footnote).foregroundStyle(Palette.ink2).multilineTextAlignment(.leading)
                Text("\(challenge.targets.map { model.city($0).emoji }.joined(separator: " ")) · \(challenge.hours)h · \(money(challenge.budget))")
                    .font(.footnote.monospaced()).foregroundStyle(Palette.ink)
                Text(challenge.targets.map { model.city($0).name }.joined(separator: ", "))
                    .font(.caption).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}
