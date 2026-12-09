package com.mweastwood.twelve_stars.wear

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

class WatchFaceXmlValidationTest {
    private fun locateWatchFaceFile(): File {
        val candidates = listOf(
            File("../watchface/src/main/res/raw/watchface.xml"),
            File("watchface/src/main/res/raw/watchface.xml"),
            File("app/android/watchface/src/main/res/raw/watchface.xml"),
        )
        return candidates.firstOrNull { it.exists() }
            ?: error("Could not locate watchface.xml from ${File(".").absolutePath}")
    }

    private fun locateWearManifestFile(): File {
        val candidates = listOf(
            File("src/main/AndroidManifest.xml"),
            File("wear/src/main/AndroidManifest.xml"),
            File("app/android/wear/src/main/AndroidManifest.xml"),
        )
        return candidates.firstOrNull { it.exists() }
            ?: error("Could not locate wear AndroidManifest.xml from ${File(".").absolutePath}")
    }

    private fun directChildElements(parent: Element): List<Element> {
        val children = parent.childNodes
        return buildList {
            for (i in 0 until children.length) {
                val node = children.item(i)
                if (node is Element) add(node)
            }
        }
    }

    @Test
    fun watchFaceXmlIsWellFormedAndHasTwelveStarsAndComplications() {
        val file = locateWatchFaceFile()
        val doc = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(file)
        val root = doc.documentElement

        assertEquals("WatchFace", root.tagName)
        assertEquals("450", root.getAttribute("width"))
        assertEquals("450", root.getAttribute("height"))
        assertEquals("CIRCLE", root.getAttribute("clipShape"))

        val colorConfigs = doc.getElementsByTagName("ColorConfiguration")
        assertEquals(1, colorConfigs.length)
        val colorConfig = colorConfigs.item(0) as Element
        assertEquals("liturgicalTheme", colorConfig.getAttribute("id"))
        assertEquals("liturgical_auto", colorConfig.getAttribute("defaultValue"))

        val colorOptions = doc.getElementsByTagName("ColorOption")
        assertEquals(6, colorOptions.length)
        val seenColorIds = mutableSetOf<String>()
        for (i in 0 until colorOptions.length) {
            val opt = colorOptions.item(i) as Element
            val id = opt.getAttribute("id")
            seenColorIds.add(id)
            val colors = opt.getAttribute("colors").trim().split(Regex("\\s+"))
            assertEquals("ColorOption $id must specify 4 palette colors", 4, colors.size)
            assertTrue(
                "ColorOption $id colors must be 8-digit ARGB hex",
                colors.all { it.matches(Regex("#[0-9A-Fa-f]{8}")) },
            )
        }
        assertFalse("Marian blue is not a liturgical color and must not be present", "marian_blue" in seenColorIds)
        assertEquals(
            setOf(
                "liturgical_auto",
                "liturgical_green",
                "liturgical_purple",
                "liturgical_red",
                "liturgical_gold",
                "liturgical_rose",
            ),
            seenColorIds,
        )

        val images = doc.getElementsByTagName("Image")
        val imageResources = (0 until images.length).map { (images.item(it) as Element).getAttribute("resource") }
        assertTrue("Dial track with 12 stars must be referenced", "dial_track" in imageResources)
        assertEquals(
            "All 3 circular subdials (9, 3, and 6 o'clock) must share the identical subdial_ring border",
            3,
            imageResources.count { it == "subdial_ring" },
        )
        for (phase in 0..7) {
            assertTrue(
                "Moon phase asset moon_phase_$phase must be wired",
                "moon_phase_$phase" in imageResources,
            )
        }

        val moonExpressions = (0 until doc.getElementsByTagName("Expression").length)
            .map { (doc.getElementsByTagName("Expression").item(it) as Element).textContent.trim() }
            .filter { it.contains("[MOON_PHASE_TYPE]") }
        assertEquals(
            "Moon phase condition should branch on [MOON_PHASE_TYPE] 0..6 with phase 7 as Default",
            7,
            moonExpressions.size,
        )

        val moonSubdialGroup = (0 until doc.getElementsByTagName("Group").length)
            .map { doc.getElementsByTagName("Group").item(it) as Element }
            .single { it.getAttribute("name") == "moon_phase_subdial" }
        val moonChildren = directChildElements(moonSubdialGroup)
        val moonPhaseConditionIndex = moonChildren.indexOfFirst { child ->
            child.tagName == "Condition" &&
                (0 until child.getElementsByTagName("Expression").length).any { idx ->
                    (child.getElementsByTagName("Expression").item(idx) as Element)
                        .textContent
                        .contains("[MOON_PHASE_TYPE]")
                }
        }
        val weatherConditionIndex = moonChildren.indexOfFirst { child ->
            child.tagName == "Condition" &&
                (0 until child.getElementsByTagName("Expression").length).any { idx ->
                    (child.getElementsByTagName("Expression").item(idx) as Element)
                        .textContent
                        .contains("[WEATHER.IS_AVAILABLE]")
                }
        }
        val subdialRingIndex = moonChildren.indexOfFirst { child ->
            child.tagName == "PartImage" &&
                directChildElements(child).any { it.tagName == "Image" && it.getAttribute("resource") == "subdial_ring" }
        }
        assertTrue("moon_phase_subdial must include a [MOON_PHASE_TYPE] Condition", moonPhaseConditionIndex >= 0)
        assertTrue("moon_phase_subdial must include a [WEATHER.IS_AVAILABLE] Condition", weatherConditionIndex >= 0)
        assertTrue(
            "Weather temperature must render above the moon_phase artwork",
            weatherConditionIndex > moonPhaseConditionIndex,
        )
        assertTrue(
            "Weather temperature must render beneath the moon subdial gold border ring",
            subdialRingIndex > weatherConditionIndex,
        )
        val weatherCondition = moonChildren[weatherConditionIndex]
        val weatherExprBlock = directChildElements(weatherCondition).single { it.tagName == "Expressions" }
        val weatherExpr = directChildElements(weatherExprBlock).single { it.tagName == "Expression" }
        val weatherExprName = weatherExpr.getAttribute("name")
        assertTrue("Weather expression must have a non-blank name", weatherExprName.isNotBlank())
        assertEquals(
            "[WEATHER.IS_AVAILABLE] && ![WEATHER.IS_ERROR]",
            weatherExpr.textContent.trim(),
        )
        val weatherCompare = directChildElements(weatherCondition).single { it.tagName == "Compare" }
        assertEquals(
            "Weather Compare must reference the weather Expression by name",
            weatherExprName,
            weatherCompare.getAttribute("expression"),
        )
        assertEquals(
            "Weather Condition should stay hidden when unavailable or errored",
            0,
            directChildElements(weatherCondition).count { it.tagName == "Default" },
        )
        val weatherPartText = directChildElements(weatherCompare).single { it.tagName == "PartText" }
        val weatherX = weatherPartText.getAttribute("x").toInt()
        val weatherY = weatherPartText.getAttribute("y").toInt()
        val weatherW = weatherPartText.getAttribute("width").toInt()
        val weatherH = weatherPartText.getAttribute("height").toInt()
        val moonSubdialWidth = moonSubdialGroup.getAttribute("width").toInt()
        assertTrue("Temperature PartText x must be within subdial", weatherX >= 0 && weatherW > 0)
        assertTrue(
            "Temperature PartText must stay within subdial horizontal bounds",
            weatherX + weatherW <= moonSubdialWidth,
        )
        assertEquals(
            "Temperature PartText must be horizontally centered inside moon_phase_subdial",
            moonSubdialWidth,
            2 * weatherX + weatherW,
        )
        assertTrue(
            "Temperature PartText must sit inside the lower cloud space below the scalloped rim",
            weatherY >= 70,
        )
        assertTrue(
            "Temperature PartText must stay clear of the bottom gold ring",
            weatherY + weatherH <= 112,
        )
        val weatherFont = weatherPartText.getElementsByTagName("Font").item(0) as Element
        assertEquals("classic_serif", weatherFont.getAttribute("family"))
        val weatherParams = weatherPartText.getElementsByTagName("Parameter")
        assertEquals(1, weatherParams.length)
        assertEquals(
            "round([WEATHER.TEMPERATURE])",
            (weatherParams.item(0) as Element).getAttribute("expression"),
        )
        val weatherTemplate = weatherPartText.getElementsByTagName("Template").item(0) as Element
        assertEquals(
            "Temperature template must format rounded integer with degree symbol",
            "%d°",
            weatherTemplate.textContent.trim(),
        )

        val fontFamilies = (0 until doc.getElementsByTagName("Font").length)
            .map { (doc.getElementsByTagName("Font").item(it) as Element).getAttribute("family") }
            .toSet()
        assertTrue("Primary watch face values must use bundled classic_serif font", "classic_serif" in fontFamilies)

        val slots = doc.getElementsByTagName("ComplicationSlot")
        assertEquals(3, slots.length)

        val seenSlotIds = mutableSetOf<String>()
        val seenPrimaryProviders = mutableSetOf<String>()
        for (i in 0 until slots.length) {
            val slot = slots.item(i) as Element
            val slotId = slot.getAttribute("slotId")
            seenSlotIds.add(slotId)
            val name = slot.getAttribute("name")
            val displayName = slot.getAttribute("displayName")
            assertTrue("Slot $slotId must have non-empty internal name", name.isNotBlank())
            assertFalse("Slot $slotId internal name should not be a @string ref", name.startsWith("@string/"))
            assertTrue(
                "Slot $slotId must have localized @string displayName",
                displayName.startsWith("@string/"),
            )

            if (slotId == "2" || slotId == "3") {
                val ovals = directChildElements(slot).filter { it.tagName == "BoundingOval" }
                assertEquals("Circular subdial slot $slotId must use BoundingOval", 1, ovals.size)
            }

            val policies = directChildElements(slot).filter { it.tagName == "DefaultProviderPolicy" }
            assertEquals("Slot $slotId must declare one DefaultProviderPolicy", 1, policies.size)
            val primaryProvider = policies.single().getAttribute("primaryProvider")
            assertTrue(
                "Slot $slotId primaryProvider must use prod package prefix for template rewriting",
                primaryProvider.startsWith("com.mweastwood.twelve_stars/"),
            )
            seenPrimaryProviders.add(primaryProvider)

            val complications = directChildElements(slot).filter { it.tagName == "Complication" }
            assertTrue("Slot $slotId must define at least one Complication", complications.isNotEmpty())
            for (comp in complications) {
                val conditions = directChildElements(comp).filter { it.tagName == "Condition" }
                assertEquals(
                    "Slot $slotId (${comp.getAttribute("type")}) should guard placeholder text with Condition",
                    1,
                    conditions.size,
                )
                val condition = conditions.single()
                val expressionsBlocks = directChildElements(condition).filter { it.tagName == "Expressions" }
                assertEquals(1, expressionsBlocks.size)
                val expressions = directChildElements(expressionsBlocks.single()).filter { it.tagName == "Expression" }
                assertEquals(1, expressions.size)
                val exprEl = expressions.single()
                val exprName = exprEl.getAttribute("name")
                assertTrue(exprName.isNotBlank())
                val exprText = exprEl.textContent.trim()
                assertTrue(
                    "Expression should guard against null text",
                    exprText.contains("[COMPLICATION.TEXT] != null"),
                )
                assertTrue(
                    "Expression should filter '--' locked placeholder",
                    exprText.contains("""[COMPLICATION.TEXT] != "--""""),
                )
                assertTrue(
                    "Expression should filter empty text",
                    exprText.contains("""[COMPLICATION.TEXT] != """""),
                )

                val compares = directChildElements(condition).filter { it.tagName == "Compare" }
                assertEquals(1, compares.size)
                val compare = compares.single()
                assertEquals(exprName, compare.getAttribute("expression"))
                val compareChildren = directChildElements(compare)
                assertEquals(
                    "Compare should wrap complication text layers in a single Group",
                    1,
                    compareChildren.size,
                )
                assertEquals("Group", compareChildren.single().tagName)

                val defaults = directChildElements(condition).filter { it.tagName == "Default" }
                if (slotId == "1") {
                    assertEquals("Top slot should show date fallback when locked", 1, defaults.size)
                    val defaultEl = defaults.single()
                    assertEquals(1, directChildElements(defaultEl).size)
                    val defaultParams = defaultEl.getElementsByTagName("Parameter")
                    val paramExprs = (0 until defaultParams.length).map { idx ->
                        (defaultParams.item(idx) as Element).getAttribute("expression")
                    }
                    assertEquals(listOf("[DAY_OF_WEEK_S]", "[MONTH_S]", "[DAY]"), paramExprs)
                } else {
                    assertEquals("Subdial slot $slotId should stay hidden when locked", 0, defaults.size)
                }
            }
        }
        assertEquals(setOf("1", "2", "3"), seenSlotIds)
        assertEquals(
            setOf(
                "com.mweastwood.twelve_stars/com.mweastwood.twelve_stars.wear.complications.LiturgicalComplicationService",
                "com.mweastwood.twelve_stars/com.mweastwood.twelve_stars.wear.complications.RosaryComplicationService",
                "com.mweastwood.twelve_stars/com.mweastwood.twelve_stars.wear.complications.GospelComplicationService",
            ),
            seenPrimaryProviders,
        )

        val groups = doc.getElementsByTagName("Group")
        assertTrue(groups.length >= 7)
        for (i in 0 until groups.length) {
            val group = groups.item(i) as Element
            assertTrue(
                "Every WFF Group must declare a non-blank name attribute",
                group.getAttribute("name").isNotBlank(),
            )
        }

        val analogClocks = doc.getElementsByTagName("AnalogClock")
        assertEquals(1, analogClocks.length)
        assertEquals(1, doc.getElementsByTagName("HourHand").length)
        assertEquals(1, doc.getElementsByTagName("MinuteHand").length)
        assertEquals(1, doc.getElementsByTagName("SecondHand").length)
    }

    @Test
    fun wearComplicationServicesAreDirectBootAware() {
        val manifest = locateWearManifestFile()
        val doc = DocumentBuilderFactory.newInstance().apply {
            isNamespaceAware = true
        }.newDocumentBuilder().parse(manifest)

        val services = doc.getElementsByTagName("service")
        val expected = setOf(
            ".complications.LiturgicalComplicationService",
            ".complications.RosaryComplicationService",
            ".complications.GospelComplicationService",
        )
        val foundDirectBootAware = mutableSetOf<String>()
        for (i in 0 until services.length) {
            val service = services.item(i) as Element
            val name = service.getAttributeNS("http://schemas.android.com/apk/res/android", "name")
            if (name in expected) {
                val directBoot = service.getAttributeNS(
                    "http://schemas.android.com/apk/res/android",
                    "directBootAware",
                )
                assertEquals("Service $name should be directBootAware", "true", directBoot)
                foundDirectBootAware.add(name)
            }
        }
        assertEquals(expected, foundDirectBootAware)
    }

    private fun locateWatchFaceManifestFile(): File {
        val candidates = listOf(
            File("../watchface/src/main/AndroidManifest.xml"),
            File("watchface/src/main/AndroidManifest.xml"),
            File("app/android/watchface/src/main/AndroidManifest.xml"),
        )
        return candidates.firstOrNull { it.exists() }
            ?: error("Could not locate watchface AndroidManifest.xml from ${File(".").absolutePath}")
    }

    @Test
    fun watchFaceManifestDeclaresWffVersion2OrHigher() {
        val manifest = locateWatchFaceManifestFile()
        val doc = DocumentBuilderFactory.newInstance().apply {
            isNamespaceAware = true
        }.newDocumentBuilder().parse(manifest)

        val properties = doc.getElementsByTagName("property")
        val formatVersions = (0 until properties.length)
            .map { properties.item(it) as Element }
            .filter {
                it.getAttributeNS("http://schemas.android.com/apk/res/android", "name") ==
                    "com.google.wear.watchface.format.version"
            }
            .map { it.getAttributeNS("http://schemas.android.com/apk/res/android", "value").toIntOrNull() }
        assertEquals(
            "WatchFace AndroidManifest must declare exactly one com.google.wear.watchface.format.version property",
            1,
            formatVersions.size,
        )
        val formatVersion = formatVersions.single()
        assertTrue(
            "WatchFace AndroidManifest must declare WFF format version >= 2 for [WEATHER.*] support, found $formatVersion",
            formatVersion != null && formatVersion >= 2,
        )

        val liturgicalThemes = (0 until properties.length)
            .map { properties.item(it) as Element }
            .filter {
                it.getAttributeNS("http://schemas.android.com/apk/res/android", "name") ==
                    "com.mweastwood.twelve_stars.liturgical_theme"
            }
            .map { it.getAttributeNS("http://schemas.android.com/apk/res/android", "value") }
        assertEquals(
            "WatchFace AndroidManifest must declare com.mweastwood.twelve_stars.liturgical_theme property once",
            listOf("\${liturgicalTheme}"),
            liturgicalThemes,
        )
    }

    private fun locateWatchFaceDrawableDir(): File {
        val candidates = listOf(
            File("../watchface/src/main/res/drawable-nodpi"),
            File("watchface/src/main/res/drawable-nodpi"),
            File("app/android/watchface/src/main/res/drawable-nodpi"),
        )
        return candidates.firstOrNull { it.isDirectory }
            ?: error("Could not locate watchface drawable-nodpi dir from ${File(".").absolutePath}")
    }

    private fun readPngDimensions(pngFile: File): Pair<Int, Int> {
        val bytes = pngFile.readBytes()
        assertTrue("${pngFile.name} must be at least 24 bytes", bytes.size >= 24)
        val expectedSignature = byteArrayOf(
            0x89.toByte(), 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        )
        assertTrue(
            "${pngFile.name} must have a valid PNG signature",
            bytes.copyOfRange(0, 8).contentEquals(expectedSignature),
        )
        assertEquals(
            "${pngFile.name} must start with an IHDR chunk",
            "IHDR",
            String(bytes, 12, 4, Charsets.US_ASCII),
        )
        val width = ((bytes[16].toInt() and 0xFF) shl 24) or
            ((bytes[17].toInt() and 0xFF) shl 16) or
            ((bytes[18].toInt() and 0xFF) shl 8) or
            (bytes[19].toInt() and 0xFF)
        val height = ((bytes[20].toInt() and 0xFF) shl 24) or
            ((bytes[21].toInt() and 0xFF) shl 16) or
            ((bytes[22].toInt() and 0xFF) shl 8) or
            (bytes[23].toInt() and 0xFF)
        return width to height
    }

    private fun parseAndValidateMonthDayExpression(expr: String): List<Pair<Int, Int>> {
        val singleClause = Regex("""^\[MONTH]\s*==\s*(\d+)\s*&&\s*\[DAY]\s*==\s*(\d+)$""")
        val parenthesizedClause = Regex("""^\(\s*\[MONTH]\s*==\s*(\d+)\s*&&\s*\[DAY]\s*==\s*(\d+)\s*\)$""")
        val trimmed = expr.trim()
        singleClause.matchEntire(trimmed)?.let { match ->
            val month = match.groupValues[1].toInt()
            val day = match.groupValues[2].toInt()
            assertTrue("Invalid month $month in: $expr", month in 1..12)
            assertTrue("Invalid day $day in: $expr", day in 1..31)
            return listOf(month to day)
        }
        val parts = trimmed.split(Regex("""\s*\|\|\s*"""))
        assertTrue(
            "Multi-date WFF expression must be '||'-separated parenthesized [MONTH]/[DAY] clauses: $expr",
            parts.size >= 2,
        )
        return parts.map { part ->
            val match = parenthesizedClause.matchEntire(part)
                ?: error("Malformed clause '$part' in WFF expression: $expr")
            val month = match.groupValues[1].toInt()
            val day = match.groupValues[2].toInt()
            assertTrue("Invalid month $month in: $expr", month in 1..12)
            assertTrue("Invalid day $day in: $expr", day in 1..31)
            month to day
        }
    }

    @Test
    fun sacredEmblemsAreSymmetricUniformAndResolveAllFeastDayPairs() {
        val file = locateWatchFaceFile()
        val drawableDir = locateWatchFaceDrawableDir()
        val doc = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(file)
        val scene = doc.getElementsByTagName("Scene").item(0) as Element
        val sceneChildren = directChildElements(scene)

        val bordersIdx = sceneChildren.indexOfFirst {
            it.tagName == "Group" && it.getAttribute("name") == "subdial_borders"
        }
        val emblemsIdx = sceneChildren.indexOfFirst {
            it.tagName == "Group" && it.getAttribute("name") == "sacred_emblems"
        }
        val clockIdx = sceneChildren.indexOfFirst { it.tagName == "AnalogClock" }
        assertTrue("sacred_emblems Group must exist in Scene", emblemsIdx >= 0)
        assertTrue("sacred_emblems must render after subdial_borders", emblemsIdx > bordersIdx)
        assertTrue("sacred_emblems must render beneath AnalogClock hands", clockIdx > emblemsIdx)

        val emblemsGroup = sceneChildren[emblemsIdx]
        val groupChildren = directChildElements(emblemsGroup)
        val ambientVariant = groupChildren.singleOrNull {
            it.tagName == "Variant" && it.getAttribute("mode") == "AMBIENT"
        }
        assertTrue("sacred_emblems must dim in AMBIENT mode", ambientVariant != null)
        assertEquals("alpha", ambientVariant!!.getAttribute("target"))

        val conditions = groupChildren.filter { it.tagName == "Condition" }
        assertEquals("sacred_emblems must have exactly 2 Conditions (7:30 left and 4:30 right)", 2, conditions.size)

        fun parseCondition(condition: Element, expectedX: Int): Pair<List<Pair<Set<Pair<Int, Int>>, String>>, String> {
            val exprBlock = directChildElements(condition).single { it.tagName == "Expressions" }
            val exprElements = directChildElements(exprBlock).filter { it.tagName == "Expression" }
            val exprByName = exprElements.associate {
                it.getAttribute("name") to it.textContent.trim()
            }
            assertEquals("Duplicate <Expression> names found in sacred_emblems", exprElements.size, exprByName.size)

            val compares = directChildElements(condition).filter { it.tagName == "Compare" }
            val compareNames = compares.map { it.getAttribute("expression") }
            assertEquals("Duplicate <Compare> expression references found", compareNames.size, compareNames.toSet().size)
            assertEquals("Every Expression must have exactly one matching Compare", exprByName.keys, compareNames.toSet())

            fun extractPartImageResource(parent: Element): String {
                val partImage = directChildElements(parent).single { it.tagName == "PartImage" }
                assertEquals(expectedX, partImage.getAttribute("x").toInt())
                assertEquals(313, partImage.getAttribute("y").toInt())
                assertEquals(40, partImage.getAttribute("width").toInt())
                assertEquals(40, partImage.getAttribute("height").toInt())
                return directChildElements(partImage).single { it.tagName == "Image" }.getAttribute("resource")
            }

            val branches = compares.map { compare ->
                val exprName = compare.getAttribute("expression")
                val expr = exprByName[exprName]
                    ?: error("Compare references unknown expression: $exprName")
                val dates = parseAndValidateMonthDayExpression(expr)
                assertEquals("Duplicate date inside expression $exprName", dates.size, dates.toSet().size)
                dates.toSet() to extractPartImageResource(compare)
            }
            val defaultEl = directChildElements(condition).single { it.tagName == "Default" }
            val defaultRes = extractPartImageResource(defaultEl)
            return branches to defaultRes
        }

        // Verify symmetric placement across 450px canvas: 95 + 315 + 40 == 450
        assertEquals(450, 95 + 315 + 40)
        val (leftBranches, leftDefault) = parseCondition(conditions[0], expectedX = 95)
        val (rightBranches, rightDefault) = parseCondition(conditions[1], expectedX = 315)

        val allWiredResources = buildSet {
            add(leftDefault)
            add(rightDefault)
            leftBranches.forEach { add(it.second) }
            rightBranches.forEach { add(it.second) }
        }
        assertEquals("All 21 sacred emblem assets must be wired", 21, allWiredResources.size)

        for (resName in allWiredResources) {
            val pngFile = File(drawableDir, "$resName.png")
            assertTrue("Missing drawable PNG for $resName", pngFile.exists())
            assertEquals(
                "Emblem $resName.png must be strictly 40x40 for uniform dial sizing",
                40 to 40,
                readPngDimensions(pngFile),
            )
        }

        fun resolve(branches: List<Pair<Set<Pair<Int, Int>>, String>>, defaultRes: String, month: Int, day: Int): String {
            val matches = branches.filter { (month to day) in it.first }
            assertTrue(
                "Date $month/$day matched multiple emblem branches: ${matches.map { it.second }}",
                matches.size <= 1,
            )
            return matches.singleOrNull()?.second ?: defaultRes
        }

        val defaultPair = "emblem_cross_latin" to "emblem_attr_dove"
        val expectedFeastPairs = mapOf(
            (12 to 25) to ("emblem_cross_chirho" to "emblem_attr_star"), // Christmas
            (1 to 6) to ("emblem_cross_chirho" to "emblem_attr_star"), // Epiphany
            (1 to 1) to ("emblem_cross_marian" to "emblem_attr_fleur"), // Mary Mother of God
            (3 to 25) to ("emblem_cross_marian" to "emblem_attr_fleur"), // Annunciation
            (8 to 15) to ("emblem_cross_marian" to "emblem_attr_fleur"), // Assumption
            (12 to 8) to ("emblem_cross_marian" to "emblem_attr_fleur"), // Immaculate Conception
            (1 to 17) to ("emblem_cross_tau" to "emblem_attr_dove"), // St. Anthony the Great
            (10 to 4) to ("emblem_cross_tau" to "emblem_attr_dove"), // St. Francis of Assisi
            (3 to 17) to ("emblem_cross_celtic" to "emblem_attr_shamrock"), // St. Patrick
            (3 to 19) to ("emblem_cross_latin" to "emblem_attr_lily"), // St. Joseph
            (6 to 13) to ("emblem_cross_tau" to "emblem_attr_lily"), // St. Anthony of Padua
            (6 to 24) to ("emblem_cross_maltese" to "emblem_attr_dove"), // St. John the Baptist
            (6 to 29) to ("emblem_cross_keys" to "emblem_attr_sword"), // Sts. Peter & Paul
            (7 to 11) to ("emblem_cross_benedict" to "emblem_attr_raven"), // St. Benedict
            (7 to 25) to ("emblem_cross_santiago" to "emblem_attr_shell"), // St. James the Greater
            (9 to 14) to ("emblem_cross_jerusalem" to "emblem_attr_dove"), // Exaltation of the Holy Cross
            (10 to 1) to ("emblem_cross_latin" to "emblem_attr_rose"), // St. Thérèse of Lisieux
            (10 to 7) to ("emblem_cross_marian" to "emblem_attr_rose"), // Our Lady of the Rosary
            (12 to 12) to ("emblem_cross_marian" to "emblem_attr_rose"), // Our Lady of Guadalupe
            (11 to 30) to ("emblem_cross_andrew" to "emblem_attr_ichthys"), // St. Andrew
        )
        assertEquals(20, expectedFeastPairs.size)

        // Exhaustively verify all 366 calendar dates (including Feb 29) have zero overlaps
        // and resolve strictly to either one of the 20 feast pairs or the default pair.
        val daysInMonthLeapYear = intArrayOf(0, 31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
        var nonDefaultDays = 0
        for (month in 1..12) {
            for (day in 1..daysInMonthLeapYear[month]) {
                val actualPair = resolve(leftBranches, leftDefault, month, day) to
                    resolve(rightBranches, rightDefault, month, day)
                val expectedPair = expectedFeastPairs[month to day] ?: defaultPair
                assertEquals("Emblem pair mismatch on $month/$day", expectedPair, actualPair)
                if (actualPair != defaultPair) nonDefaultDays++
            }
        }
        assertEquals("Exactly 20 feast days should override the default pair", 20, nonDefaultDays)
    }
}
