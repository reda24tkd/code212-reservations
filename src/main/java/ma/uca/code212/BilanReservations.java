package ma.uca.code212;

import java.time.Duration;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Indicateurs métier calculés sur un instantané des réservations.
 */
public record BilanReservations(int nombre, long minutes, int demandeurs,
                                int materiels, long dureeMin, long dureeMax) {
    public static BilanReservations calculer(List<Reservation> reservations) {
        int nombre = 0;
        long minutes = 0;
        long minimum = Long.MAX_VALUE;
        long maximum = 0;
        Set<String> demandeurs = new HashSet<>();
        Set<String> materiels = new HashSet<>();

        for (Reservation reservation : reservations) {
            long duree = Duration.between(reservation.debut(), reservation.fin()).toMinutes();
            nombre++;
            minutes += duree;
            demandeurs.add(reservation.demandeur());
            materiels.add(reservation.materiel());

            if (duree < minimum) {
                minimum = duree;
            }
            if (duree > maximum) {
                maximum = duree;
            }
        }

        if (nombre == 0) {
            return new BilanReservations(0, 0, 0, 0, 0, 0);
        }

        int nombreDemandeurs = demandeurs.size();
        int nombreMateriels = materiels.size();
        return new BilanReservations(nombre, minutes, nombreDemandeurs,
            nombreMateriels, minimum, maximum);
    }
}
