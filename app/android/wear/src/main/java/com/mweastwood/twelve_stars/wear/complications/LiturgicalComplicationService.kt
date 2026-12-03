package com.mweastwood.twelve_stars.wear.complications

import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import androidx.wear.watchface.complications.data.ComplicationData
import androidx.wear.watchface.complications.data.ComplicationType
import androidx.wear.watchface.complications.data.LongTextComplicationData
import androidx.wear.watchface.complications.data.MonochromaticImage
import androidx.wear.watchface.complications.data.PlainComplicationText
import androidx.wear.watchface.complications.data.ShortTextComplicationData
import androidx.wear.watchface.complications.datasource.ComplicationRequest
import androidx.wear.watchface.complications.datasource.SuspendingComplicationDataSourceService
import com.mweastwood.twelve_stars.wear.MainActivity
import com.mweastwood.twelve_stars.wear.R
import com.mweastwood.twelve_stars.wear.data.LiturgicalDayInfo
import com.mweastwood.twelve_stars.wear.data.LiturgicalRepository
import com.mweastwood.twelve_stars.wear.watchfacepush.WatchFacePushController
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale

internal object LiturgicalComplicationFormatter {
    private val shortDateFormatter = DateTimeFormatter.ofPattern("EEE, MMM d", Locale.US)

    private val shortFeastNames = mapOf(
        "All Saints" to "All Saints",
        "Ash Wednesday" to "Ash Wednesday",
        "Easter Sunday of the Resurrection of the Lord" to "Easter Sunday",
        "Good Friday (Celebration of the Passion of the Lord)" to "Good Friday",
        "Holy Saturday (Easter Vigil)" to "Holy Saturday",
        "Holy Thursday (Evening Mass of the Lord's Supper)" to "Holy Thursday",
        "Mary, the Holy Mother of God" to "Holy Mother of God",
        "Nativity of St. John the Baptist" to "St. John Baptist",
        "Our Lord Jesus Christ, King of the Universe" to "Christ the King",
        "Palm Sunday of the Passion of the Lord" to "Palm Sunday",
        "Pentecost Sunday" to "Pentecost",
        "St. Joseph, Spouse of the Blessed Virgin Mary" to "St. Joseph",
        "Sts. Peter and Paul, Apostles" to "Sts. Peter & Paul",
        "The Annunciation of the Lord" to "Annunciation",
        "The Assumption of the Blessed Virgin Mary" to "Assumption",
        "The Baptism of the Lord" to "Baptism of Christ",
        "The Epiphany of the Lord" to "Epiphany",
        "The Holy Family of Jesus, Mary and Joseph" to "Holy Family",
        "The Immaculate Conception of the Blessed Virgin Mary" to "Immac. Conception",
        "The Most Holy Body and Blood of Christ (Corpus Christi)" to "Corpus Christi",
        "The Most Holy Trinity" to "Holy Trinity",
        "The Most Sacred Heart of Jesus" to "Sacred Heart",
        "The Nativity of the Lord (Christmas)" to "Christmas",
        "The Nativity of the Lord" to "Christmas",
    )

    private val seasonSundayRegex = Regex("""^(\d+(?:st|nd|rd|th))\s+Sunday\s+of\s+(Advent|Lent|Easter)\b.*$""")
    private val ordinarySundayRegex = Regex("""^(\d+(?:st|nd|rd|th))\s+Sunday\s+in\s+Ordinary Time\b.*$""")

    fun formatDateTitle(date: LocalDate): String {
        return date.format(shortDateFormatter)
    }

    fun formatSeasonTitle(dayInfo: LiturgicalDayInfo?): String {
        return dayInfo?.seasonName?.takeIf { it.isNotBlank() } ?: "Twelve Stars"
    }

    fun formatDayText(dayInfo: LiturgicalDayInfo?): String {
        return dayInfo?.displayTitle?.takeIf { it.isNotBlank() } ?: "Daily Prayer"
    }

    /**
     * Concise liturgical label sized for the watch face top serif line (~18 chars max)
     * so feasts, Sundays, and ordinary ferias never awkwardly truncate on the dial.
     */
    fun formatWatchDayText(dayInfo: LiturgicalDayInfo?): String {
        if (dayInfo == null) return "Daily Prayer"

        val feast = dayInfo.feastName?.trim()?.takeIf { it.isNotBlank() }
        if (feast != null) {
            shortFeastNames[feast]?.let { return it }
            val stripped = feast.substringBefore(" (").trim()
            return if (stripped.length > 18 && stripped.startsWith("The ")) {
                stripped.removePrefix("The ").trim()
            } else {
                stripped
            }
        }

        val week = dayInfo.weekName.trim()
        return when {
            week.contains("Gaudete Sunday", ignoreCase = true) -> "Gaudete Sunday"
            week.contains("Laetare Sunday", ignoreCase = true) -> "Laetare Sunday"
            week.contains("Divine Mercy Sunday", ignoreCase = true) -> "Divine Mercy Sun."
            seasonSundayRegex.matches(week) -> {
                val match = seasonSundayRegex.matchEntire(week)!!
                "${match.groupValues[1]} Sun. ${match.groupValues[2]}"
            }
            ordinarySundayRegex.matches(week) -> {
                val match = ordinarySundayRegex.matchEntire(week)!!
                "${match.groupValues[1]} Sun. Ord."
            }
            week.endsWith("of Holy Week", ignoreCase = true) -> "Holy Week"
            week.endsWith("in the Octave of Easter", ignoreCase = true) -> "Easter Octave"
            else -> {
                val season = dayInfo.seasonName.trim()
                when {
                    season.equals("Sacred Paschal Triduum", ignoreCase = true) -> "Paschal Triduum"
                    season.isNotBlank() -> season
                    week.isNotBlank() -> week
                    else -> "Daily Prayer"
                }
            }
        }
    }

    fun formatRosaryMystery(dayInfo: LiturgicalDayInfo?, date: LocalDate): String {
        val raw = dayInfo?.rosaryMystery?.takeIf { it.isNotBlank() }
            ?: when (date.dayOfWeek) {
                java.time.DayOfWeek.MONDAY, java.time.DayOfWeek.SATURDAY -> "joyful"
                java.time.DayOfWeek.TUESDAY, java.time.DayOfWeek.FRIDAY -> "sorrowful"
                java.time.DayOfWeek.THURSDAY -> "luminous"
                else -> "glorious"
            }
        return raw.replaceFirstChar { it.uppercase() }
    }
}

class LiturgicalComplicationService : SuspendingComplicationDataSourceService() {
    override fun getPreviewData(type: ComplicationType): ComplicationData? {
        return buildComplicationData(
            type = type,
            title = "Sun, Nov 29",
            shortText = "1st Sun. Advent",
            longText = "1st Sunday of Advent",
            tapAction = null,
        )
    }

    override suspend fun onComplicationRequest(request: ComplicationRequest): ComplicationData? {
        val today = LocalDate.now()
        val dayInfo = runCatching {
            resources.openRawResource(R.raw.liturgical_calendar).use { stream ->
                LiturgicalRepository.loadFromStream(stream).dayForDate(today)
            }
        }.getOrNull()

        dayInfo?.let { WatchFacePushController.syncColorInBackground(this, it.color) }

        return buildComplicationData(
            type = request.complicationType,
            title = LiturgicalComplicationFormatter.formatDateTitle(today),
            shortText = LiturgicalComplicationFormatter.formatWatchDayText(dayInfo),
            longText = LiturgicalComplicationFormatter.formatDayText(dayInfo),
            tapAction = createLaunchPendingIntent(this),
        )
    }

    private fun buildComplicationData(
        type: ComplicationType,
        title: String,
        shortText: String,
        longText: String,
        tapAction: PendingIntent?,
    ): ComplicationData? {
        val icon = MonochromaticImage.Builder(
            Icon.createWithResource(this, R.drawable.ic_liturgical_cross),
        ).build()

        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(
                text = PlainComplicationText.Builder(shortText).build(),
                contentDescription = PlainComplicationText.Builder("$title: $longText").build(),
            )
                .setTitle(PlainComplicationText.Builder(title).build())
                .setMonochromaticImage(icon)
                .setTapAction(tapAction)
                .build()

            ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(
                text = PlainComplicationText.Builder(longText).build(),
                contentDescription = PlainComplicationText.Builder("$title: $longText").build(),
            )
                .setTitle(PlainComplicationText.Builder(title).build())
                .setMonochromaticImage(icon)
                .setTapAction(tapAction)
                .build()

            else -> null
        }
    }

    companion object {
        fun createLaunchPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            return PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        fun componentName(context: Context): ComponentName {
            return ComponentName(context, LiturgicalComplicationService::class.java)
        }
    }
}
