package com.droplet.droplet

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.TextView
import app.cash.paparazzi.DeviceConfig
import app.cash.paparazzi.Paparazzi
import com.android.resources.NightMode
import org.junit.Rule
import org.junit.Test

/**
 * Captures des trois widgets, rendues sans téléphone à partir des VRAIES
 * dispositions XML, remplies avec des données d'exemple. Elles montrent
 * le dessin ; elles ne prouvent pas le comportement sur un lanceur réel.
 */
class CapturesWidgets {
    @get:Rule
    val paparazzi = Paparazzi(deviceConfig = DeviceConfig.PIXEL_6, theme = "android:Theme.Material.Light.NoActionBar")

    private val maintenant = System.currentTimeMillis()
    private val exemples = listOf(
        WidgetsAccueil.Discussion("a", "/chat/a", "Awa Ngono", 3, maintenant - 4 * 60_000, false),
        WidgetsAccueil.Discussion("b", "/group/b", "Famille Djimeli", 12, maintenant - 40 * 60_000, true),
        WidgetsAccueil.Discussion("c", "/chat/c", "Kevin", 1, maintenant - 3 * 3_600_000, false),
        WidgetsAccueil.Discussion("d", "/chat/d", "Brenda T.", 0, maintenant - 26 * 3_600_000, false),
    )

    private fun cadre(largeurDp: Int, hauteurDp: Int, fondSombre: Boolean, vue: View): View {
        val c = paparazzi.context
        val d = c.resources.displayMetrics.density
        return FrameLayout(c).apply {
            setBackgroundColor(if (fondSombre) 0xFF1A1F2B.toInt() else 0xFFB9C6D8.toInt())
            setPadding((24 * d).toInt(), (24 * d).toInt(), (24 * d).toInt(), (24 * d).toInt())
            addView(vue, FrameLayout.LayoutParams((largeurDp * d).toInt(), (hauteurDp * d).toInt()))
        }
    }

    private fun nonLus(): View {
        val c = paparazzi.context
        val racine = LayoutInflater.from(c).inflate(R.layout.widget_non_lus, null) as ViewGroup
        val total = racine.findViewById<TextView>(R.id.w_total)
        total.visibility = View.VISIBLE
        total.text = "16"
        racine.findViewById<View>(R.id.w_vide).visibility = View.GONE
        // La liste du lanceur vient d'un service ; ici on pose les lignes à la main.
        val liste = racine.findViewById<ListView>(R.id.w_liste)
        val parent = liste.parent as ViewGroup
        val lignes = LinearLayout(c).apply { orientation = LinearLayout.VERTICAL }
        for (dsc in exemples.filter { it.nonLus > 0 }) {
            val l = LayoutInflater.from(c).inflate(R.layout.widget_non_lus_ligne, lignes, false)
            l.findViewById<ImageView>(R.id.l_avatar).setImageBitmap(WidgetsAccueil.avatar(c, dsc, 42))
            l.findViewById<TextView>(R.id.l_nom).text = dsc.nom
            l.findViewById<TextView>(R.id.l_sous).text = if (dsc.nonLus == 1) "1 nouveau message" else "${dsc.nonLus} nouveaux messages"
            l.findViewById<TextView>(R.id.l_heure).text = WidgetsAccueil.heure(c, dsc.quand)
            l.findViewById<TextView>(R.id.l_badge).text = WidgetsAccueil.compte(dsc.nonLus)
            lignes.addView(l)
        }
        parent.removeView(liste)
        parent.addView(lignes, 0)
        return racine
    }

    private fun chats(): View {
        val c = paparazzi.context
        val racine = LayoutInflater.from(c).inflate(R.layout.widget_chats, null)
        val ids = listOf(
            listOf(R.id.c0_avatar, R.id.c0_badge, R.id.c0_nom),
            listOf(R.id.c1_avatar, R.id.c1_badge, R.id.c1_nom),
            listOf(R.id.c2_avatar, R.id.c2_badge, R.id.c2_nom),
            listOf(R.id.c3_avatar, R.id.c3_badge, R.id.c3_nom),
        )
        for ((i, d) in exemples.withIndex()) {
            racine.findViewById<ImageView>(ids[i][0]).setImageBitmap(WidgetsAccueil.avatar(c, d, 56))
            val b = racine.findViewById<TextView>(ids[i][1])
            b.visibility = if (d.nonLus > 0) View.VISIBLE else View.GONE
            b.text = WidgetsAccueil.compte(d.nonLus)
            racine.findViewById<TextView>(ids[i][2]).text = d.nom.substringBefore(' ')
        }
        return racine
    }

    private fun statut(): View = LayoutInflater.from(paparazzi.context).inflate(R.layout.widget_statut, null)

    @Test fun nonLusClair() = paparazzi.snapshot(cadre(330, 260, false, nonLus()))
    @Test fun chatsClair() = paparazzi.snapshot(cadre(330, 130, false, chats()))
    @Test fun statutClair() = paparazzi.snapshot(cadre(170, 170, false, statut()))

    @Test fun nonLusSombre() {
        paparazzi.unsafeUpdateConfig(DeviceConfig.PIXEL_6.copy(nightMode = NightMode.NIGHT))
        paparazzi.snapshot(cadre(330, 260, true, nonLus()))
    }

    @Test fun chatsSombre() {
        paparazzi.unsafeUpdateConfig(DeviceConfig.PIXEL_6.copy(nightMode = NightMode.NIGHT))
        paparazzi.snapshot(cadre(330, 130, true, chats()))
    }
}
