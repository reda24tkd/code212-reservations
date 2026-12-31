package ma.uca.code212;

import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ApplicationTest {
    private final HttpClient client = HttpClient.newHttpClient();
    private HttpServer serveur;

    @BeforeEach
    void demarrer() throws IOException {
        serveur = Application.demarrer(0);
    }

    @AfterEach
    void arreter() {
        serveur.stop(0);
    }

    private HttpResponse<String> appeler(String methode, String chemin) throws Exception {
        var uri = URI.create("http://127.0.0.1:" + serveur.getAddress().getPort() + chemin);
        var requete = HttpRequest.newBuilder(uri)
            .method(methode, HttpRequest.BodyPublishers.noBody()).build();
        return client.send(requete, HttpResponse.BodyHandlers.ofString());
    }

    @Test
    void healthRepondOk() throws Exception {
        var reponse = appeler("GET", "/health");
        assertEquals(200, reponse.statusCode());
        assertEquals("ok\n", reponse.body());
    }

    @Test
    void materielsRetourneLeCatalogueTrie() throws Exception {
        var reponse = appeler("GET", "/materiels");
        assertEquals(200, reponse.statusCode());
        assertEquals("3D-01 Imprimante 3D\nCAM-01 Caméra\nVR-01 Casque VR\n", reponse.body());
    }

    @Test
    void reservationsContientLaReservationDeDemonstration() throws Exception {
        var reponse = appeler("GET", "/reservations");
        assertEquals(200, reponse.statusCode());
        assertTrue(reponse.body().contains("CAM-01"));
        assertTrue(reponse.body().contains("Equipe demo"));
    }

    @Test
    void routeInconnueRetourne404() throws Exception {
        assertEquals(404, appeler("GET", "/health/detail").statusCode());
    }

    @Test
    void methodeNonAutoriseeRetourne405() throws Exception {
        var reponse = appeler("POST", "/reservations");
        assertEquals(405, reponse.statusCode());
        assertEquals("GET", reponse.headers().firstValue("Allow").orElseThrow());
    }
}
