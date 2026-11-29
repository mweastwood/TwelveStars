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

        val colorOptions = doc.getElementsByTagName("ColorOption")
        assertEquals(6, colorOptions.length)

        val partImages = doc.getElementsByTagName("PartImage")
        assertTrue(partImages.length >= 12)

        val slots = doc.getElementsByTagName("ComplicationSlot")
        assertEquals(3, slots.length)

        for (i in 0 until slots.length) {
            val slot = slots.item(i) as Element
            val slotId = slot.getAttribute("slotId")
            val name = slot.getAttribute("name")
            val displayName = slot.getAttribute("displayName")
            assertTrue("Slot $slotId must have non-empty internal name", name.isNotBlank())
            assertFalse("Slot $slotId internal name should not be a @string ref", name.startsWith("@string/"))
            assertTrue(
                "Slot $slotId must have localized @string displayName",
                displayName.startsWith("@string/"),
            )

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
                val expressions = condition.getElementsByTagName("Expression")
                assertEquals(1, expressions.length)
                val exprText = expressions.item(0).textContent.trim()
                assertTrue(
                    "Expression should filter '--' locked placeholder",
                    exprText.contains("""[COMPLICATION.TEXT] != "--""""),
                )
                val compares = directChildElements(condition).filter { it.tagName == "Compare" }
                assertEquals(1, compares.size)
                assertEquals(
                    "WFF Compare must contain exactly one child element",
                    1,
                    directChildElements(compares.single()).size,
                )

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
                    assertEquals("Bottom slot $slotId should stay hidden when locked", 0, defaults.size)
                }
            }
        }

        val groups = doc.getElementsByTagName("Group")
        assertTrue(groups.length >= 5)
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
}
