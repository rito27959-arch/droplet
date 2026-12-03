package com.droplet.droplet

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

/**
 * WIDGET 3 — PUBLIER UN STATUT, dans l'esprit d'iMessage.
 *
 * Il ne montre rien de privé et ne permet pas d'écrire sur l'écran
 * d'accueil : il ouvre Droplet directement sur l'écriture du statut.
 * Le statut s'écrit et part de l'application, par le même chemin que
 * d'habitude.
 */
class WidgetStatut : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            val v = RemoteViews(context.packageName, R.layout.widget_statut)
            v.setOnClickPendingIntent(R.id.w_racine, WidgetsAccueil.intention(context, "statut", 4400 + id))
            manager.updateAppWidget(id, v)
        }
    }
}
