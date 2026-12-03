package com.droplet.droplet

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Shader
import android.graphics.Typeface
import android.text.format.DateUtils
import org.json.JSONArray

/**
 * CE QUE PARTAGENT LES TROIS WIDGETS D'ÉCRAN D'ACCUEIL.
 *
 * ── ⚠️ ILS NE LISENT JAMAIS LA BASE DE DONNÉES ────────────────────────
 *
 * Un widget est réveillé par Android à n'importe quel moment, y compris
 * pendant que l'application écrit. Deux processus sur le même fichier
 * SQLite, c'est la base corrompue — et elle contient des conversations
 * qu'aucun serveur ne peut restituer. L'application dépose donc un
 * résumé dans les préférences partagées (`flutter.widget_discussions`),
 * et les widgets le lisent. Une lecture ne corrompt rien.
 *
 * ── CE QU'ILS AFFICHENT, ET CE QU'ILS N'AFFICHENT PAS ─────────────────
 *
 * Le nom de la discussion, le nombre de messages non lus et l'heure.
 * JAMAIS le texte d'un message : un écran d'accueil se lit par-dessus
 * l'épaule, dans un taxi ou au marché.
 */
object WidgetsAccueil {

    const val EXTRA_ROUTE = "droplet_route"
    private const val CLE = "flutter.widget_discussions"

    data class Discussion(
        val cle: String,
        val route: String,
        val nom: String,
        val nonLus: Int,
        val quand: Long,
        val groupe: Boolean,
    )

    fun lire(context: Context): List<Discussion> {
        val brut = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString(CLE, null) ?: return emptyList()
        return try {
            val t = JSONArray(brut)
            (0 until t.length()).map {
                val o = t.getJSONObject(it)
                Discussion(
                    cle = o.optString("cle"),
                    route = o.optString("route"),
                    nom = o.optString("nom").ifBlank { "Sans nom" },
                    nonLus = o.optInt("nonLus"),
                    quand = o.optLong("t"),
                    groupe = o.optBoolean("groupe"),
                )
            }.filter { it.route.startsWith("/") }
        } catch (e: Exception) {
            emptyList()
        }
    }

    /** Écrit le résumé déposé par Flutter et redessine les widgets posés. */
    fun publier(context: Context, json: String) {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit().putString(CLE, json).apply()
        rafraichirTout(context)
    }

    fun rafraichirTout(context: Context) {
        val m = AppWidgetManager.getInstance(context)
        for (classe in listOf(WidgetNonLus::class.java, WidgetChats::class.java, WidgetStatut::class.java)) {
            val ids = m.getAppWidgetIds(ComponentName(context, classe))
            if (ids.isEmpty()) continue
            if (classe == WidgetNonLus::class.java) {
                @Suppress("DEPRECATION")
                m.notifyAppWidgetViewDataChanged(ids, R.id.w_liste)
            }
            context.sendBroadcast(Intent(context, classe).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            })
        }
    }

    /** Ouvre Droplet sur [route] (« /chat/… », « /group/… », « statut »). */
    fun intention(context: Context, route: String?, code: Int): PendingIntent {
        val i = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (route != null) putExtra(EXTRA_ROUTE, route)
        }
        // IMMUTABLE : obligatoire depuis Android 12, et rien ne doit pouvoir
        // réécrire la destination.
        return PendingIntent.getActivity(context, code, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    /** L'heure à la manière d'une messagerie : 14:32, « hier », ou la date. */
    fun heure(context: Context, t: Long): String {
        if (t <= 0) return ""
        val jour = { x: Long -> java.util.Calendar.getInstance().apply { timeInMillis = x }.let { it.get(java.util.Calendar.YEAR) * 1000 + it.get(java.util.Calendar.DAY_OF_YEAR) } }
        val aujourdhui = jour(System.currentTimeMillis())
        return when {
            jour(t) == aujourdhui -> DateUtils.formatDateTime(context, t, DateUtils.FORMAT_SHOW_TIME)
            jour(t + DateUtils.DAY_IN_MILLIS) == aujourdhui -> "hier"
            else -> DateUtils.formatDateTime(context, t, DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_NUMERIC_DATE or DateUtils.FORMAT_NO_YEAR)
        }
    }

    fun compte(n: Int) = if (n > 99) "99+" else n.toString()

    // ── Les avatars : un rond en dégradé et les initiales, comme Telegram ──
    private val degrades = arrayOf(
        intArrayOf(0xFFFF885E.toInt(), 0xFFFF516A.toInt()), // rouge
        intArrayOf(0xFFFFCD6A.toInt(), 0xFFFFA85C.toInt()), // orange
        intArrayOf(0xFF82B1FF.toInt(), 0xFF665FFF.toInt()), // violet
        intArrayOf(0xFFA0DE7E.toInt(), 0xFF54CB68.toInt()), // vert
        intArrayOf(0xFF53EDD6.toInt(), 0xFF28C9B7.toInt()), // turquoise
        intArrayOf(0xFF72D5FD.toInt(), 0xFF2A9EF1.toInt()), // bleu
        intArrayOf(0xFFE0A2F3.toInt(), 0xFFD669ED.toInt()), // rose
    )

    fun avatar(context: Context, d: Discussion, tailleDp: Int): Bitmap {
        // 2× la taille en dp suffit à rester net sans gonfler ce qu'on
        // envoie au lanceur (les RemoteViews ont une limite de taille).
        val px = (tailleDp * context.resources.displayMetrics.density).toInt().coerceAtMost(tailleDp * 2).coerceAtLeast(48)
        val b = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
        val c = Canvas(b)
        val couleurs = degrades[Math.floorMod(d.cle.hashCode(), degrades.size)]
        val fond = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(0f, 0f, 0f, px.toFloat(), couleurs[0], couleurs[1], Shader.TileMode.CLAMP)
        }
        c.drawCircle(px / 2f, px / 2f, px / 2f, fond)
        val texte = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFFFFFFFF.toInt()
            textSize = px * 0.38f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        val y = px / 2f - (texte.descent() + texte.ascent()) / 2
        c.drawText(initiales(d.nom), px / 2f, y, texte)
        return b
    }

    private fun initiales(nom: String): String {
        val mots = nom.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
        val lettres = mots.take(2).mapNotNull { m -> m.firstOrNull { it.isLetterOrDigit() }?.uppercaseChar() }
        return lettres.joinToString("").ifEmpty { "?" }
    }
}
