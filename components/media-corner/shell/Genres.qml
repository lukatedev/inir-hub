pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Genre names as the catalogues call them, and as the person reads them.
Singleton {
    id: root

    readonly property var names: ({
        "Action": Translation.tr("Action"), "Adventure": Translation.tr("Adventure"), "Animation": Translation.tr("Animation"),
        "Biography": Translation.tr("Biography"), "Comedy": Translation.tr("Comedy"), "Crime": Translation.tr("Crime"),
        "Documentary": Translation.tr("Documentary"), "Drama": Translation.tr("Drama"), "Family": Translation.tr("Family"),
        "Fantasy": Translation.tr("Fantasy"), "History": Translation.tr("History"), "Horror": Translation.tr("Horror"),
        "Mystery": Translation.tr("Mystery"), "Romance": Translation.tr("Romance"), "Sci-Fi": Translation.tr("Sci-Fi"),
        "Sport": Translation.tr("Sport"), "Sports": Translation.tr("Sport"), "Thriller": Translation.tr("Thriller"),
        "War": Translation.tr("War"), "Western": Translation.tr("Western"), "Slice of Life": Translation.tr("Slice of Life"),
        "Psychological": Translation.tr("Psychological"), "Supernatural": Translation.tr("Supernatural"),
        "Mecha": Translation.tr("Mecha"), "Music": Translation.tr("Music"), "Musical": Translation.tr("Music")
    })
    readonly property var screen: ["Action", "Adventure", "Animation", "Comedy", "Crime", "Documentary", "Drama", "Family", "Fantasy", "History", "Horror", "Mystery", "Romance", "Sci-Fi", "Thriller", "War", "Western"]
    readonly property var anime: ["Action", "Adventure", "Comedy", "Drama", "Fantasy", "Horror", "Mecha", "Music", "Mystery", "Psychological", "Romance", "Sci-Fi", "Slice of Life", "Sports", "Supernatural", "Thriller"]

    function say(name: string): string { return root.names[name] ?? name }

    function runtime(text: string): string {
        const min = parseInt(text)
        if (!(min > 0)) return ""
        return min < 60 ? Translation.tr("%1 min").arg(min) : Translation.tr("%1 h %2 min").arg(Math.floor(min / 60)).arg(min % 60)
    }

    // What is known about a title, shortest first. Nothing is made up: what the catalogue leaves out is left out.
    function facts(item: var): var {
        const out = []
        if (item.year) out.push(String(item.year).replace(/–$/, ""))
        const seasons = item.seasons?.length ?? 0
        if (seasons > 0) out.push(seasons === 1 ? Translation.tr("1 season") : Translation.tr("%1 seasons").arg(seasons))
        else if (item.episodes > 1) out.push(Translation.tr("%1 episodes").arg(item.episodes))
        else if (root.runtime(item.runtime ?? "")) out.push(root.runtime(item.runtime))
        if (item.authors?.length > 0) out.push(item.authors[0])
        if (item.score > 0) out.push((item.sourceType === "anilist" ? "AniList " : "IMDb ") + Number(item.score).toLocaleString(Qt.locale(), "f", 1))
        return out
    }
}
