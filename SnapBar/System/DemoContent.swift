import Foundation

/// Textes d'exemple des écrans de démonstration et des captures du README (`-SnapBarSnapshots`),
/// dans la langue de l'interface. Données fictives : aucun nom réel.
struct DemoContent {
    let selection: String
    let corrected: String
    let translationLanguage: String
    let translation: String
    let composeOriginal: String
    let composeCorrected: String
    let askRequest: String
    let askAnswer: String
    let captured: String
    let extractText: String
    let extractTable: [[String]]
    let replyMessage: String
    let drafts: [ReplyDraft]
    /// Historique : titre, texte de départ, résultat (dans l'ordre des styles de `historyEntries`).
    let history: [[String]]

    /// Entrées d'historique de démonstration (icône, couleur, app et ancienneté fixes).
    func historyEntries(now: Date) -> [HistoryEntry] {
        let looks: [(icon: String, tint: String)] = [
            ("checkmark.seal.fill", "green"), ("arrowshape.turn.up.left.fill", "mint"),
            ("globe", "cyan"), ("briefcase.fill", "indigo"),
        ]
        let apps = ["Mail", "Outlook", "Windows App", "Teams"]
        let ages: [TimeInterval] = [40, 900, 7200, 90000]
        return history.indices.map { i in
            HistoryEntry(date: now.addingTimeInterval(-ages[i]), title: history[i][0], icon: looks[i].icon,
                         tint: looks[i].tint, input: history[i][1], output: history[i][2], app: apps[i],
                         diffable: i == 0 || i == 2)
        }
    }

    static var current: DemoContent {
        Bundle.main.preferredLocalizations.first == "en" ? english : french
    }

    static let french = DemoContent(
        selection: "Bonjour, je suis aller au marcher hier avec mes amis.",
        corrected: "Bonjour, je suis allé au marché hier avec mes amis.",
        translationLanguage: "anglais",
        translation: "Hello, I went to the market yesterday with my friends.",
        composeOriginal: "Bonjour, je voulais savoir si on pourrais décaler la réunion a jeudi car je suis pas dispo mardi",
        composeCorrected: "Bonjour, je voulais savoir si on pourrait décaler la réunion à jeudi, car je ne suis pas "
            + "disponible mardi.",
        askRequest: "Rédige un mail court pour décaler la réunion de mardi à jeudi",
        askAnswer: "Bonjour à tous,\n\nJe vous propose de décaler la réunion de mardi à jeudi, même heure. "
            + "Dites-moi si cela vous convient.\n\nMerci et bonne journée",
        captured: "Merci de valider le devis avant vendredi, le client attend notre retour pour lancer la commande.",
        extractText: "Rendez-vous mercredi 16 décembre 2026 à 14h30 au 12 rue de la Paix, 75002 Paris. "
            + "Dossier n° 2024-00187 · contact : 06 12 34 56 78 · julie.martin@exemple.fr",
        extractTable: [["Produit", "Qté", "Prix"], ["Licence", "3", "450 €"], ["Support", "1", "1 200 €"]],
        replyMessage: "Bonjour Sam, est-ce que tu peux m'envoyer le devis mis à jour avant vendredi ? "
            + "Le client veut lancer la commande la semaine prochaine. Merci, Julie",
        drafts: [
            ReplyDraft(
                id: 0,
                label: "Accepter",
                text: "Bonjour Julie, pas de souci, je te prépare le devis mis à jour et je te l'envoie avant "
                    + "vendredi sans faute. Bon courage pour la commande !"
            ),
            ReplyDraft(
                id: 1,
                label: "Décliner",
                text: "Bonjour Julie, malheureusement je ne pourrai pas tenir ce délai : j'ai beaucoup de "
                    + "dossiers en cours. Est-ce que lundi pourrait convenir ?"
            ),
            ReplyDraft(
                id: 2,
                label: "Demander une précision",
                text: "Bonjour Julie, je m'en occupe ! Y a-t-il des modifications précises à "
                    + "intégrer, ou seulement une mise à jour des tarifs ?"
            ),
        ],
        history: [
            ["Corriger", "la reunion et reporter a jeudi", "La réunion est reportée à jeudi."],
            ["Réponse · Accepter", "Peux-tu m'envoyer le devis ?", "Bonjour Julie, pas de souci, je te prépare "
                + "le devis mis à jour et je te l'envoie avant vendredi sans faute. Bon courage pour la commande !"],
            ["En anglais", "Merci pour votre retour rapide.", "Thank you for your quick feedback."],
            ["Ton pro", "", "Je reviens vers vous dès que j'ai plus d'informations sur le planning de livraison."],
        ]
    )

    static let english = DemoContent(
        selection: "Hi, I goed to the market yesterday with my freinds.",
        corrected: "Hi, I went to the market yesterday with my friends.",
        translationLanguage: "French",
        translation: "Salut, je suis allé au marché hier avec mes amis.",
        composeOriginal: "Hi, i wanted to know if we could move the meeting to thursday cause im not avaliable tuesday",
        composeCorrected: "Hi, I wanted to know if we could move the meeting to Thursday, because I'm not "
            + "available on Tuesday.",
        askRequest: "Write a short email to move the meeting from Tuesday to Thursday",
        askAnswer: "Hi everyone,\n\nCould we move the meeting from Tuesday to Thursday, same time? "
            + "Let me know if that works for you.\n\nThanks, and have a great day",
        captured: "Please approve the quote before Friday, the client is waiting for our answer to place the order.",
        extractText: "Meeting on Wednesday, December 16, 2026 at 2:30 PM at 350 Fifth Avenue, New York, NY 10118. "
            + "Case no. 2024-00187 · contact: (212) 555-0147 · julia.martin@example.com",
        extractTable: [["Product", "Qty", "Price"], ["License", "3", "$450"], ["Support", "1", "$1,200"]],
        replyMessage: "Hi Sam, could you send me the updated quote before Friday? "
            + "The client wants to place the order next week. Thanks, Julia",
        drafts: [
            ReplyDraft(
                id: 0,
                label: "Accept",
                text: "Hi Julia, no problem, I'll prepare the updated quote and send it to you before Friday "
                    + "for sure. Good luck with the order!"
            ),
            ReplyDraft(
                id: 1,
                label: "Decline",
                text: "Hi Julia, unfortunately I won't be able to make that deadline: I have a lot on my "
                    + "plate right now. Would Monday work for you?"
            ),
            ReplyDraft(
                id: 2,
                label: "Ask for details",
                text: "Hi Julia, I'm on it! Are there specific changes to include, or just "
                    + "updated prices?"
            ),
        ],
        history: [
            ["Fix", "the meeting is postpone to thursday", "The meeting is postponed to Thursday."],
            ["Reply · Accept", "Could you send me the quote?", "Hi Julia, no problem, I'll prepare the updated "
                + "quote and send it to you before Friday for sure. Good luck with the order!"],
            ["To French", "Thanks for your quick feedback.", "Merci pour votre retour rapide."],
            ["Pro tone", "", "I'll get back to you as soon as I have more information about the delivery schedule."],
        ]
    )
}
