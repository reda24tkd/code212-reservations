package ma.uca.code212;

import java.time.LocalDateTime;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertEquals;

class BilanReservationsTest {
    private final ServiceReservations service = new ServiceReservations();
    private final LocalDateTime debut = LocalDateTime.of(2026, 12, 15, 9, 0);

    @Test
    void bilanVide() {
        assertEquals(new BilanReservations(0, 0, 0, 0, 0, 0), service.bilan());
    }

    @Test
    void bilanCalculeLesDureesEtLesValeursDistinctes() {
        service.reserver("CAM-01", "Equipe A", debut, debut.plusMinutes(60));
        service.reserver("VR-01", "Equipe A", debut, debut.plusMinutes(30));
        service.reserver("CAM-01", "Equipe B", debut.plusHours(1), debut.plusMinutes(150));
        assertEquals(new BilanReservations(3, 180, 2, 2, 30, 90), service.bilan());
    }

    @Test
    void bilanApresAnnulation() {
        var premiere = service.reserver("CAM-01", "Equipe A", debut, debut.plusHours(1));
        service.reserver("VR-01", "Equipe B", debut, debut.plusMinutes(45));
        service.annuler(premiere.id());
        assertEquals(new BilanReservations(1, 45, 1, 1, 45, 45), service.bilan());
    }
}
