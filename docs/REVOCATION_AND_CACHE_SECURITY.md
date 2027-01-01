# Taival — käyttöoikeuden peruminen ja Firestore-välimuisti

## Turvallisuusmalli

Kahden ennalta hyväksytyn Firebase-käyttäjän lista sijaitsee
`_internal/approvedUsers` -dokumentissa. Vain luotettu ylläpitäjä saa
muuttaa hyväksyntää; asiakassovellus ei voi lukea eikä muuttaa dokumenttia.

Käyttöoikeuden peruuttaminen on erotettava kolmesta asiasta:

1. **Uusi palvelinpyyntö:** Firestore Security Rules estää perutun
   käyttäjän `get`-, `list`- ja kirjoituspyynnöt.
2. **Jo ladattu tieto:** vanha tapahtumadata voi edelleen olla sovelluksen
   muistissa tai Firestore SDK:n välimuistissa. Säännöt eivät itsessään
   poista jo ladattua dataa eivätkä kirjaa käyttäjää ulos Firebase Authista.
3. **Käyttöliittymä:** nykyinen Flutter-näkymä tyhjentää edelliset tapahtumat
   uuden `loadRange`-haun alussa ja näyttää latausvirheen epäonnistuessa.
   Jo avoinna olevan ruudun reaaliaikaista tyhjentymistä ilman uutta hakua
   ei ole vielä todistettu.

Käyttäjälle ei saa luvata etäpyyhintää, vaikka uudet palvelinpyynnöt
estetään. Aiemmin vastaanotetut tiedot voivat säilyä selaimessa.

## Testi A — kaksi edelleen kirjautunutta Firebase SDK -istuntoa

```powershell
npm.cmd run test:security:revocation
```

Ajo käynnistää demo-projektin Firebase Auth- ja Firestore-emulaattorit,
luo vain synteettiset käyttäjät ja käyttää kahta erillistä nimettyä
Firebase-sovellusinstanssia. Se:

- vahvistaa molempien hyväksyttyjen käyttäjien onnistuneet palvelinluvut;
- korvaa B:n hyväksynnän emulaattorin luotetussa testikontekstissa **B:n
  istunnon pysyessä kirjautuneena**;
- edellyttää B:n seuraavan `getDocFromServer`-pyynnön hylkäämistä
  `permission-denied`-virheeseen;
- vahvistaa A:n palvelinluvun jatkuvan normaalisti;
- tarkastelee B:n `getDocFromCache`-tulosta ja tulostaa
  `CACHE_OBSERVATION`-rivin (havainto, ei läpäisyväite);
- palauttaa B:n hyväksynnän vain väliaikaisessa emulaattorissa ja tarkistaa
  uuden palvelinluvun onnistuvan.

**Huom:** `getDocFromCache` on SDK:n välimuistihavainto, ei testi siitä,
tyhjeneekö selaimen pysyvä IndexedDB-tallennus. Jälkimmäinen vaatii
erillisen testin oikealla selainprofiililla.

## Testi B — Chrome-selaimen istunnon aikainen peruminen

```powershell
npm.cmd run test:browser:sessions
```

Aiemmin hyväksytty A/B/ulkopuolinen-selaintesti sisältää nyt lisävaiheen:
kun B:n kalenteri on käytössä, luotettu emulaattoritesti korvaa B:n UID:n.
Testi varmistaa, että B:n Firebase Auth -istunto on edelleen kirjautuneena,
mutta **uusi** kalenterin lataus näyttää virheen. Testi ei väitä, että
jo selaimessa näkyvä tapahtuma katoaisi ilman uudelleenlatausta.

Molemmat testiajot tyhjentävät/käynnistävät omat emulaattorinsa.
Niitä ei tule suorittaa yhtä aikaa samoissa porteissa.

## Turvallisuusrajoitukset

- Vain `demo-taival-integration`, localhost Auth 9099 ja Firestore 8080.
- Ei tuotantotunnuksia, oikeita käyttäjätietoja eikä pilvipalvelun käyttöä.
- Ei Firebase deploy -komentoja.
- Selainkalenteri käyttää edelleen `firestore-emulator-readonly`-tilaa.
- Emulaattorin luotettu `withSecurityRulesDisabled`-operaatio sallitaan
  ainoastaan testin valmistelu- ja hyväksynnän perumisvaiheissa.

## Vielä avoimet hyväksymisvaatimukset

- Miten sovellus tyhjentää jo näkyvät tapahtumat käyttöoikeuden peruuntuessa
  ilman käyttäjän toimintaa? Nykyinen kertalataus ei takaa sitä.
- Miten käsitellään palvelinyhteyden katoaminen ja offline-välimuistin
  sisältämä arkaluonteinen data?
- Miten Firestore-pysyvä välimuisti, selainprofiilin vaihto, uloskirjautuminen
  ja käyttäjätilin vaihto toimivat eri laitteilla?
- Käyttäjän käyttöoikeuden peruuttaminen tulee erottaa normaalista
  verkkovirheestä ja pelkästä editointikonfliktista.

Älä tee tuotantodeployta, yhdistä PR #58:aa `main`-haaraan tai ota
Firestore-kirjoituksia käyttöön ennen näiden vaatimusten tarkastelua.

## Lisätesti C — avoin ruutu, offline ja käyttäjän vaihto

Laajennetussa `test:browser:sessions`-ajossa luodaan vain emulaattoriin
kuluvalle päivälle yksityinen tapahtuma nimeltä
`Taival PRIVATE CACHE PROBE browser emulator only`. B:n pitää ensin
**nähdä** tämä tapahtuma, jotta vanhan datan säilymisestä voidaan tehdä
todellinen havainto.

1. Kun B:n kalenteri on avoinna, Playwright asettaa **vain B:n**
   selainkontekstin offline-tilaan. Lokirivi
   `OFFLINE_OBSERVATION event still visible on open screen=...`
   näyttää, onko tapahtuma edelleen näkyvissä. Tämä on UI-muistihavainto,
   ei offline-palvelinkyselyn onnistuminen.
2. Verkkoyhteys palautetaan, ja B:n hyväksyntä korvataan emulaattorissa
   ilman B:n sivun vaihtamista. Lokirivi
   `REVOCATION_OPEN_SCREEN_OBSERVATION event still visible without navigation=...`
   kertoo, säilyykö jo piirretty tapahtuma. Arvo `true` osoittaa
   toimenpidettä vaativan käytettävyys-/tietosuojarajoituksen, ei
   Firestore-sääntöjen ohitusta.
3. B:ltä vaaditaan **uuden** kalenterilatauksen
   `permission-denied`-virhettä ja sen jälkeen varmistetaan,
   ettei testitapahtuma näy.
4. B kirjautuu ulos, päivittää kirjautumissivun ja varmistetaan,
   ettei testitapahtuma ole näkyvissä.
5. Samassa eristetyssä selainprofiilissa kirjaudutaan ulkopuolisena
   käyttäjänä. Uusi palvelinlataus on estettävä, eikä testitapahtuma
   saa näkyä.

**Testin rajaus:** Chrome-selainkontekstin `setOffline(true)` ja avoimen
ruudun tarkistus eivät todista Firestore SDK:n pysyvän IndexedDB-välimuistin
pyyhkiytymistä, eivätkä ne todista suojausta laitteen paikallista
tallennusta lukevia hyökkääjiä vastaan. Tässä vaiheessa mitataan
UI:n jo näyttämää tietoa sekä uuden palvelinluvun ja käyttäjän vaihdon
käyttäytymistä. Firestore Security Rules -säännöt eivät voi peruuttaa
tietoa, joka on jo ladattu käyttäjän laitteelle.

Uusia C-vaiheen testejä ei merkitä hyväksytyiksi ennen onnistuneita
paikallisia emulaattoriajoja.

## Kehitysvaihe: palvelintarkistukseen sidottu kalenterinäkymä (1.1.2027)

Tämä on **toteutettu kehityshaaraan, mutta uusia regressio- ja selaintestejä
ei ole vielä ajettu onnistuneesti**.

- Kun `firestore-emulator-readonly` otetaan eksplisiittisesti käyttöön,
  `FirestoreCalendarAccessVerifier` lukee
  `calendars/shared`-dokumentin `GetOptions(source: Source.server)`-asetuksella.
  Välimuistista ladattu dokumentti **ei** kelpaa hyväksynnän todisteeksi.
- `CalendarScreen` estää yksityisten tapahtumien näyttämisen tarkistuksen
  aikana. Uusi tarkistus alkaa 15 sekunnin välein ja sen aikakatkaisu on
  8 sekuntia. Jokainen tarkistus mitätöi aiemmat tapahtumahaut ja poistaa
  ladatut tapahtumat `CalendarEventsController`-oliosta.
- `permission-denied` näyttää viestin
  **Käyttöoikeus kalenteriin on päättynyt.**
- Yhteyskatko, aikakatkaisu ja muu palvelinvirhe käsitellään turvallisesti:
  **Yhteys katkesi. Kalenterin käyttöoikeutta ei voida tarkistaa.**
  Tämä ei väitä oikeuden peruuntuneen, mutta poistaa etätapahtumat näkyvistä
  kunnes palvelin hyväksyy uuden tarkistuksen.
- Kirjautumistilan päättyminen mitätöi kesken olevat tarkistukset ja tyhjentää
  controllerin. Uusi tarkistus käynnistyy kirjautumisen jälkeen.
- Käyttäjä voi yrittää `Tarkista uudelleen` -painikkeella heti.
- **Vain Firestore-emulaattorin read-only-esikatselu saa verifioijan**.
  Paikallinen `SharedPreferences`-tapahtumavarasto toimii edelleen vanhalla
  tavalla. Pilvipalvelun käyttöä ei ole otettu käyttöön.

**Käytettävyysrajoitus:** kalenteri tyhjennetään myös onnistuneen
15 sekunnin välein tapahtuvan tarkistuksen ajaksi. Tämä näkyy käyttäjälle
toistuvana tarkistus- ja lataustilana. Ratkaisua tulee hienosäätää ennen
tuotantoon siirtymistä (esimerkiksi kuuntelija, turvatila ja sopiva
uudelleentarkistuksen aikataulu).

**Tietoturvarajoitus:** tarkistus ei ole välitön käyttöoikeuden perumisen
push-ilmoitus. Juuri perumisen jälkeen jo näytetty tieto voi pysyä näkyvissä
seuraavan tarkistuksen alkamiseen saakka, enintään noin 15 sekunnin
normaalissa aktiivisessa välilehdessä (taustavälilehden ajastimet voivat
viivästyä). Tämä ei takaa mitään tietoa pois käyttäjän laitteelta.
Firestore SDK:n muistissa ja paikallisessa tallennuksessa jo oleva
aineisto ei välttämättä poistu.

### Uudet testit

```powershell
flutter test test/features/calendar/presentation/calendar_access_security_test.dart
npm.cmd run test:browser:sessions
```

Widget-testit tarkistavat odottavan palvelintarkistuksen, hylätyn
käyttöoikeuden, verkkokatkon ja vanhentuneen asynkronisen haun
mitätöinnin. Selainkoe tarkistaa lisäksi, että aiemmin näkyvä yksityinen
testitapahtuma katoaa **ilman sivun vaihtamista** viimeistään seuraavan
onnistuneesti suoritetun kieltävän tarkistuksen jälkeen, ja että
verkkokatko piilottaa sen kun käyttöoikeuden tarkistus epäonnistuu.
Nämä ovat uusia regressiovaatimuksia, eivät vielä hyväksyttyjä tuloksia.
