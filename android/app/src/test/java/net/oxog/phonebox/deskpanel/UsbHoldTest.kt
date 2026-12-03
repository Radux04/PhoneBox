package net.oxog.phonebox.deskpanel

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class UsbHoldTest {
    @Test fun holdsOnlyForAnotherComputerSoonAfterUsb() {
        assertTrue(AgentLink.mustHoldForUsb("mac", "laptop", 10_000, 9_000))
        assertFalse(AgentLink.mustHoldForUsb("mac", "laptop", 20_000, 9_000)) // unplugged
        assertFalse(AgentLink.mustHoldForUsb("mac", "mac", 10_000, 9_000))
        assertFalse(AgentLink.mustHoldForUsb("mac", null, 10_000, 9_000))
        assertFalse(AgentLink.mustHoldForUsb("mac", "laptop", 1_000, 0)) // USB never answered
    }
}
