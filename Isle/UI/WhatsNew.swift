import AVFoundation
import StoreKit
import SwiftUI

/// Quando mostrare "Novità": una volta sola, a chi aveva già Isle e apre per la prima volta
/// un aggiornamento importante. Chi installa adesso non la vede: per lui è tutto nuovo.
enum WhatsNewGate {
    /// La versione che questa schermata racconta (le prime due cifre): si cambia a ogni aggiornamento grosso,
    /// insieme ai testi qui sotto. Le correzioni (1.2.1) non la fanno ricomparire.
    /// Solo in Xcode e TestFlight: Impostazioni chiede di rimostrarla.
    static let replay = Notification.Name("whatsNewReplay")
    static let release = "1.2"
    private static let seenKey = "whatsNewSeen"

    private static var appRelease: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        return v.split(separator: ".").prefix(2).joined(separator: ".")
    }

    /// Da chiamare quando le isole sono caricate (non durante il ripristino da iCloud).
    static func shouldShow(hasIslands: Bool) -> Bool {
        let d = UserDefaults.standard
        guard appRelease == release, d.string(forKey: seenKey) != release else { return false }
        // Nessuna isola: ha appena installato. Si segna la versione e non si mostra niente.
        guard hasIslands else { d.set(release, forKey: seenKey); return false }
        return true
    }

    static func markSeen() { UserDefaults.standard.set(release, forKey: seenKey) }

}

/// Le novità dell'aggiornamento, una schermata per mondo nuovo, poi la richiesta di recensione:
/// arriva dopo una buona notizia, non interrompe chi sta usando l'isola e la vede solo chi Isle la usa davvero.
struct WhatsNewView: View {
    let onDone: () -> Void

    @Environment(\.requestReview) private var requestReview
    @Environment(\.openURL) private var openURL
    /// 0 e 1: i due mondi nuovi, uno alla volta, così si vedono tutti e due. 2: la recensione.
    @State private var page = 0
    @State private var asked = false
    private let lands: [Habitat] = [.village, .santa]

    private var reviewing: Bool { page >= lands.count }
    private var land: Habitat { lands[min(page, lands.count - 1)] }

    var body: some View {
        ZStack {
            if reviewing {
                review.transition(.opacity.combined(with: .offset(y: 16)))
            } else {
                news.transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Lo sfondo sta dietro e non decide le misure: l'immagine a tutto schermo è più grande dello schermo,
        // e nello stesso ZStack spingeva titolo e pulsante fuori dai bordi.
        .background {
            ZStack {
                backdrop
                LinearGradient(stops: [.init(color: .black.opacity(0.34), location: 0), .init(color: .clear, location: 0.24),
                                       .init(color: .clear, location: 0.6), .init(color: .black.opacity(0.45), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                if reviewing { Color(hex: 0x14102A).opacity(0.72).transition(.opacity) }
            }
            .ignoresSafeArea()
        }
        .statusBarHidden()
        .onAppear {
            _ = Analytics.log("whats_new_shown", ["release": WhatsNewGate.release])
            // Ogni mondo nuovo con la sua musica; sulla recensione e alla chiusura torna quella di prima.
            Music.shared.preview(land)
        }
        .onChange(of: page) { _, p in if p < lands.count { Music.shared.preview(lands[p]) } }
        .onDisappear { Music.shared.preview(nil) }
    }

    /// Ogni mondo ha un'immagine fissa, che compare subito, e sopra lo stesso sfondo in movimento:
    /// il video parte dal fotogramma dell'immagine, quindi l'isola prende vita senza stacchi.
    private var backdrop: some View {
        Color.black.overlay {
            ForEach(lands) { l in
                if l == land {
                    let name = l == .santa ? "whatsnew-santa" : "whatsnew-village"
                    Color.clear
                        .overlay { Image(name).resizable().scaledToFill() }
                        .overlay { LoopVideo(name: name) }
                        .transition(.opacity)
                }
            }
        }
        .clipped()
    }

    // MARK: novità

    private var news: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(L("Novità").uppercased())
                    .font(.cozy(12, .bold))
                    .tracking(1.4)
                    .opacity(0.8)
                Text(land.name)
                    .font(.book(36, .bold))
                    .id(land)
                    .transition(.opacity.combined(with: .offset(y: 8)))
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.3), radius: 6, y: 1)
            .padding(.top, 56)
            Spacer()
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(land == .santa ? L("Il Natale cresce con le tue abitudini") : L("Costruisci un borgo, una casa alla volta"))
                        .font(.book(22, .bold)).foregroundStyle(Theme.ink)
                    Text(land == .santa
                         ? L("Il grande albero, l'officina dei giocattoli, le renne e gli elfi. Fino a Babbo Natale.")
                         : L("Al posto di piante e animali: case, botteghe, il faro e la torre dell'orologio. E gli abitanti che vengono a viverci."))
                        .font(.cozy(15, .medium)).foregroundStyle(Theme.ink.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Le novità che valgono per tutti e due i mondi: sull'ultima schermata, sotto il suo testo.
                if page == lands.count - 1 {
                    Divider()
                    row("📅", L("Il calendario, rifatto"),
                        L("Un mese alla volta, con i tuoi traguardi e quello che hai costruito ogni giorno."))
                    row("🎵", L("Musiche nuove"),
                        L("Ogni villaggio ha la sua, da ascoltare mentre cresce."))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.paper.opacity(0.96), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 18, y: 8)
            .id(page)
            .transition(.opacity.combined(with: .offset(y: 10)))
            Button(L("Continua")) { next() }
                .buttonStyle(PrimaryButton())
                .padding(.top, 16)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func row(_ emoji: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(emoji).font(.system(size: 24))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.cozy(16, .bold)).foregroundStyle(Theme.ink)
                Text(text).font(.cozy(13.5, .medium)).foregroundStyle(Theme.ink.opacity(0.66))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func next() {
        // Dal primo mondo al secondo.
        if page < lands.count - 1 {
            withAnimation(.easeInOut(duration: 0.5)) { page += 1 }
            return
        }
        // La recensione si chiede ogni volta che compare questa schermata: quando compare lo si decide a mano,
        // cambiando `WhatsNewGate.release`, quindi non serve nessun'altra attesa.
        WhatsNewGate.markSeen()
        Music.shared.preview(nil)
        withAnimation(.easeInOut(duration: 0.45)) { page = lands.count }
        _ = Analytics.log("review_screen_shown")
    }

    // MARK: recensione

    private var review: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button { onDone() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(.white.opacity(0.18), in: Circle())
                }
                .accessibilityLabel(L("Chiudi"))
            }
            .padding(.top, 14)
            Spacer()
            HStack(spacing: 8) {
                ForEach(0..<5, id: \.self) { _ in
                    Image(systemName: "star.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(LinearGradient(colors: [Color(hex: 0xFFF3C4), Theme.gold], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Theme.gold.opacity(0.6), radius: 10)
                }
            }
            Text(L("Aiutaci a crescere"))
                .font(.book(34, .bold))
                .padding(.top, 22)
            Text(L("Le tue 5 stelle aiutano altre persone a trovare Isle e a tenere fede alle loro abitudini."))
                .font(.cozy(16, .medium))
                .opacity(0.92)
                .multilineTextAlignment(.center)
                .padding(.top, 10)
                .padding(.horizontal, 12)
            Spacer()
            Spacer()
            if Brand.supportURL != nil {
                Button(L("Non ti convince? Scrivici")) {
                    _ = Analytics.log("review_screen_feedback")
                    if let url = Brand.supportURL { openURL(url) }
                }
                .font(.cozy(14, .semibold))
                .underline()
                .opacity(0.9)
                .padding(.bottom, 14)
            }
            Button(asked ? L("Scrivi una recensione") : L("Continua")) {
                if asked {
                    _ = Analytics.log("review_screen_write")
                    if let url = Brand.reviewURL { openURL(url) }
                    onDone()
                } else {
                    // Le stelle le mostra Apple, se vuole: dopo, chi ne ha voglia può scrivere due righe o chiudere.
                    _ = Analytics.log("review_screen_cta")
                    requestReview()
                    withAnimation(.easeInOut(duration: 0.3)) { asked = true }
                }
            }
            .buttonStyle(PaperButton())
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }
}


/// Un breve video muto in loop, preso dalla cartella Video dell'app. Finché non ha il primo fotogramma è trasparente.
private struct LoopVideo: UIViewRepresentable {
    let name: String

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        var looper: AVPlayerLooper?
        var player: AVQueuePlayer?
    }

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = false
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp4", subdirectory: "Video") else { return v }
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        v.looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        v.player = player
        v.playerLayer.player = player
        v.playerLayer.videoGravity = .resizeAspectFill
        player.play()
        return v
    }

    func updateUIView(_ v: PlayerView, context: Context) {}

    static func dismantleUIView(_ v: PlayerView, coordinator: ()) {
        v.player?.pause()
        v.looper = nil
    }
}
