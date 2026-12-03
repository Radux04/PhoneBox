package net.oxog.phonebox.deskpanel

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ScreenFollowTest {
    @Test fun followsOnlyFromTheFront() {
        assertEquals(ScreenFollow.DARKEN, ScreenFollow.step(was = false, off = true, inFront = true, following = false))
        assertEquals(ScreenFollow.NONE, ScreenFollow.step(was = false, off = true, inFront = false, following = false))
        assertEquals(ScreenFollow.NONE, ScreenFollow.step(was = null, off = true, inFront = true, following = false))
        assertEquals(ScreenFollow.NONE, ScreenFollow.step(was = true, off = true, inFront = true, following = false))
        assertEquals(ScreenFollow.WAKE, ScreenFollow.step(was = true, off = false, inFront = false, following = true))
        assertEquals(ScreenFollow.NONE, ScreenFollow.step(was = true, off = false, inFront = false, following = false))
    }

    @Test fun aTitleCannotPretend() {
        assertTrue(ScreenFollow.isOff("""{"ts":1,"screenOff":true}"""))
        assertFalse(ScreenFollow.isOff("""{"screenOff":false,"t":"\"screenOff\":true"}"""))
    }
}
