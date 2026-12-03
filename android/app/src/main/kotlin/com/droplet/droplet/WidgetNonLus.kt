package com.droplet.droplet

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService

/**
 * WIDGET 1 — LES DISCUSSIONS NON LUES, comme celui de WhatsApp.
 *
 * Une liste qui défile, la plus récente en haut ; le total en pastille
 * dans l'en-tête ; un toucher ouvre la discussion. Il se redessine dès
 * que Droplet dépose un nouveau résumé, c'est-à-dire à chaque message
 * reçu tant que Droplet tourne (le service mesh le garde éveillé).
 */
class WidgetNonLus : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val discussions = WidgetsAccueil.lire(context).filter { it.nonLus > 0 }
        val total = discussions.sumOf { it.nonLus }
        for (id in ids) {
            val v = RemoteViews(context.packageName, R.layout.widget_non_lus)

            // La liste vient d'un service : c'est la seule façon d'avoir une
            // vraie liste qui défile dans un widget. L'URI unique par widget
            // empêche Android de servir une liste mise en cache pour un autre.
            val service = Intent(context, ServiceNonLus::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            @Suppress("DEPRECATION")
            v.setRemoteAdapter(R.id.w_liste, service)
            v.setEmptyView(R.id.w_liste, R.id.w_vide)

            // Chaque ligne complète ce modèle avec sa route. MUTABLE est
            // ici obligatoire : c'est le seul moyen d'y ajouter la route
            // de la ligne touchée ; la destination, elle, reste figée.
            val modele = PendingIntent.getActivity(
                context, 4100 + id,
                Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
            )
            v.setPendingIntentTemplate(R.id.w_liste, modele)

            if (total > 0) {
                v.setViewVisibility(R.id.w_total, View.VISIBLE)
                v.setTextViewText(R.id.w_total, WidgetsAccueil.compte(total))
            } else {
                v.setViewVisibility(R.id.w_total, View.GONE)
            }
            v.setOnClickPendingIntent(R.id.w_entete, WidgetsAccueil.intention(context, "/chats", 4000 + id))
            manager.updateAppWidget(id, v)
        }
        @Suppress("DEPRECATION")
        manager.notifyAppWidgetViewDataChanged(ids, R.id.w_liste)
    }
}

class ServiceNonLus : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = Lignes(applicationContext)

    private class Lignes(private val context: Context) : RemoteViewsFactory {
        private var discussions = emptyList<WidgetsAccueil.Discussion>()

        override fun onCreate() {}
        override fun onDestroy() {}

        override fun onDataSetChanged() {
            discussions = WidgetsAccueil.lire(context).filter { it.nonLus > 0 }.sortedByDescending { it.quand }
        }

        override fun getCount() = discussions.size

        override fun getViewAt(position: Int): RemoteViews {
            val d = discussions.getOrNull(position) ?: return RemoteViews(context.packageName, R.layout.widget_non_lus_ligne)
            return RemoteViews(context.packageName, R.layout.widget_non_lus_ligne).apply {
                setImageViewBitmap(R.id.l_avatar, WidgetsAccueil.avatar(context, d, 42))
                setTextViewText(R.id.l_nom, d.nom)
                setTextViewText(
                    R.id.l_sous,
                    if (d.nonLus == 1) "1 nouveau message" else "${WidgetsAccueil.compte(d.nonLus)} nouveaux messages",
                )
                setTextViewText(R.id.l_heure, WidgetsAccueil.heure(context, d.quand))
                setTextViewText(R.id.l_badge, WidgetsAccueil.compte(d.nonLus))
                setOnClickFillInIntent(R.id.l_racine, Intent().putExtra(WidgetsAccueil.EXTRA_ROUTE, d.route))
            }
        }

        override fun getLoadingView(): RemoteViews? = null
        override fun getViewTypeCount() = 1
        override fun getItemId(position: Int) = discussions.getOrNull(position)?.cle?.hashCode()?.toLong() ?: position.toLong()
        override fun hasStableIds() = true
    }
}
