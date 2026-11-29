package com.mweastwood.twelve_stars.wear.complications

import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import com.mweastwood.twelve_stars.wear.data.LiturgicalDayInfo
import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.LocalDate

class LiturgicalComplicationFormatterTest {
    @Test
    fun formatsFeastDayAndOrdinaryDay() {
        val christmas = LiturgicalDayInfo(
            date = LocalDate.of(2026, 12, 25),
            season = "christmas",
            seasonName = "Christmas",
            color = LiturgicalColor.WHITE,
            colorName = "White/Gold",
            feastName = "The Nativity of the Lord",
            weekName = "Christmas",
            sundayCycle = "A",
            weekdayCycle = "II",
            rosaryMystery = "sorrowful",
        )

        assertEquals("Christmas", LiturgicalComplicationFormatter.formatSeasonTitle(christmas))
        assertEquals("The Nativity of the Lord", LiturgicalComplicationFormatter.formatDayText(christmas))
        assertEquals("Sorrowful", LiturgicalComplicationFormatter.formatRosaryMystery(christmas, christmas.date))
    }

    @Test
    fun fallsBackGracefullyWhenDayInfoIsNull() {
        val monday = LocalDate.of(2026, 11, 23)
        val thursday = LocalDate.of(2026, 11, 26)
        val sunday = LocalDate.of(2026, 11, 22)

        assertEquals("Twelve Stars", LiturgicalComplicationFormatter.formatSeasonTitle(null))
        assertEquals("Daily Prayer", LiturgicalComplicationFormatter.formatDayText(null))
        assertEquals("Daily Prayer", LiturgicalComplicationFormatter.formatWatchDayText(null))
        assertEquals("Joyful", LiturgicalComplicationFormatter.formatRosaryMystery(null, monday))
        assertEquals("Luminous", LiturgicalComplicationFormatter.formatRosaryMystery(null, thursday))
        assertEquals("Glorious", LiturgicalComplicationFormatter.formatRosaryMystery(null, sunday))
    }

    @Test
    fun formatsWatchDayTextConciselyForFeastsSundaysAndFerias() {
        fun sample(
            seasonName: String = "Ordinary Time",
            feastName: String? = null,
            weekName: String = "Saturday of the 34th Week in Ordinary Time",
        ) = LiturgicalDayInfo(
            date = LocalDate.of(2026, 11, 28),
            season = "ordinaryTime",
            seasonName = seasonName,
            color = LiturgicalColor.GREEN,
            colorName = "Green",
            feastName = feastName,
            weekName = weekName,
            sundayCycle = "A",
            weekdayCycle = "II",
            rosaryMystery = "joyful",
        )

        assertEquals("Ordinary Time", LiturgicalComplicationFormatter.formatWatchDayText(sample()))
        assertEquals(
            "1st Sun. Advent",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Advent", weekName = "1st Sunday of Advent"),
            ),
        )
        assertEquals(
            "Gaudete Sunday",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Advent", weekName = "3rd Sunday of Advent (Gaudete Sunday)"),
            ),
        )
        assertEquals(
            "Laetare Sunday",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Lent", weekName = "4th Sunday of Lent (Laetare Sunday)"),
            ),
        )
        assertEquals(
            "34th Sun. Ord.",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Ordinary Time", weekName = "34th Sunday in Ordinary Time"),
            ),
        )
        assertEquals(
            "Christmas",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Christmas", feastName = "The Nativity of the Lord (Christmas)"),
            ),
        )
        assertEquals(
            "Immac. Conception",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(
                    seasonName = "Advent",
                    feastName = "The Immaculate Conception of the Blessed Virgin Mary",
                ),
            ),
        )
        assertEquals(
            "Holy Week",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Lent", weekName = "Tuesday of Holy Week"),
            ),
        )
        assertEquals(
            "Easter Octave",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Easter Season", weekName = "Thursday in the Octave of Easter"),
            ),
        )
        assertEquals(
            "Paschal Triduum",
            LiturgicalComplicationFormatter.formatWatchDayText(
                sample(seasonName = "Sacred Paschal Triduum", weekName = "Triduum"),
            ),
        )
    }

    @Test
    fun formatsWatchGospelShortCitationForSubdial() {
        assertEquals("Mt 5:1-12", GospelComplicationFormatter.formatWatchShortCitation("Mt 5:1-12"))
        assertEquals("Lk 1:1-4", GospelComplicationFormatter.formatWatchShortCitation("Lk 1:1-4"))
        assertEquals("Lk 21:34", GospelComplicationFormatter.formatWatchShortCitation("Lk 21:34-36"))
        assertEquals("Mk 7:1", GospelComplicationFormatter.formatWatchShortCitation("Mk 7:1-8, 14-15, 21-23"))
        assertEquals("Jn 20:1", GospelComplicationFormatter.formatWatchShortCitation("Jn 20:1 and 2-8"))
        assertEquals("Read", GospelComplicationFormatter.formatWatchShortCitation(null))
        assertEquals("Read", GospelComplicationFormatter.formatWatchShortCitation("   "))
    }
}
