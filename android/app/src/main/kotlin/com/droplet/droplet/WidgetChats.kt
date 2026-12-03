package com.droplet.droplet

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.view.View
import android.widget.RemoteViews

/**
 * WIDGET 2 — LES DISCUSSIONS, comme le widget « Chats » de Telegram iOS.
 *
 * Les quatre discussions les plus récentes : un avatar rond en dégradé,
 * le nom dessous, les non-lus en pastille. Un toucher ouvre la
 * discussion.
 */
class WidgetChats : AppWidgetProvider() {

    private val cases = arrayOf(
        intArrayOf(R.id.c0_case, R.id.c0_avatar, R.id.c0_badge, R.id.c0_nom),
        intArrayOf(R.id.c1_case, R.id.c1_avatar, R.id.c1_badge, R.id.c1_nom),
        intArrayOf(R.id.c2_case, R.id.c2_avatar, R.id.c2_badge, R.id.c2_nom),
        intArrayOf(R.id.c3_case, R.id.c3_avatar, R.id.c3_badge, R.id.c3_nom),
    )

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val recentes = WidgetsAccueil.lire(context).sortedByDescending { it.quand }.take(4)
        for (id in ids) {
            val v = RemoteViews(context.packageName, R.layout.widget_chats)
            v.setViewVisibility(R.id.w_vide, if (recentes.isEmpty()) View.VISIBLE else View.GONE)
            v.setViewVisibility(R.id.w_grille, if (recentes.isEmpty()) View.GONE else View.VISIBLE)
            for ((i, ids4) in cases.withIndex()) {
                val (caseId, avatarId, badgeId, nomId) = ids4.toList()
                val d = recentes.getOrNull(i)
                if (d == null) {
                    v.setViewVisibility(caseId, View.INVISIBLE)
                    continue
                }
                v.setViewVisibility(caseId, View.VISIBLE)
                v.setImageViewBitmap(avatarId, WidgetsAccueil.avatar(context, d, 56))
                v.setTextViewText(nomId, d.nom.substringBefore(' '))
                if (d.nonLus > 0) {
                    v.setViewVisibility(badgeId, View.VISIBLE)
                    v.setTextViewText(badgeId, WidgetsAccueil.compte(d.nonLus))
                } else {
                    v.setViewVisibility(badgeId, View.GONE)
                }
                v.setOnClickPendingIntent(caseId, WidgetsAccueil.intention(context, d.route, 4200 + id * 4 + i))
            }
            v.setOnClickPendingIntent(R.id.w_vide, WidgetsAccueil.intention(context, "/chats", 4300 + id))
            manager.updateAppWidget(id, v)
        }
    }
}
