# Taival: kahden erillisen selainistunnon turvallisuustestaus (Issue #57)

## Rajaus

Tämä on **aito Chrome-selaimen käyttöliittymään kohdistuva savutesti**. Se käyttää
Playwrightin kahta erillistä `BrowserContext`-ympäristöä, joilla on eri
evästeet, localStorage ja IndexedDB. Kolmannessa kontekstissa on
ulkopuolinen Firebase-emulaattorin testikäyttäjä.

Se eroaa `integration_test/firestore_event_repository_test.dart` -testistä:
siinä testataan kahta erillistä Firebase SDK -instanssia yhden selaimen sisällä,
tässä kahta erillistä **selainkontekstia** ja sovelluksen näkymien toimintoja.

Testattavat ominaisuudet:

1. Kirjautumaton selain A ja B eivät saa avata `/calendar`-reittiä.
2. Julkinen `/register` ohjaa kirjautumiseen.
3. Käyttäjä A ja käyttäjä B kirjautuvat omiin eristettyihin istuntoihinsa.
4. A:n asetuksissa näkyy vain A:n sähköposti, B:n asetuksissa B:n.
5. Hyväksymättömän kirjautuneen käyttäjän Firestore-tapahtumien luku
   hylätään: kalenterin lataus näyttää virheen, eikä näytä jaettuja tapahtumia.
6. A:n uloskirjautuminen estää reitin suoran avaamisen, sivun uudelleen
   lataamisen sekä selaimen Takaisin-painikkeen kautta paluun kalenteriin.
7. B pysyy kirjautuneena ja saa edelleen avata kalenterin A:n uloskirjautumisen
   jälkeen.

Testi **ei** vahvista käyttöoikeuden perumista jo avatusta istunnosta reaaliaikaisesti
ilman uutta Firestore-pyyntöä, offline-välimuistin puhdistamista eikä eri
tietokoneella toimivia selainprofiileja. Nämä ovat jatkotarkistuksia.

## Eristäminen ja turvallisuus

- Käynnistys käyttää vain Firebase-emulaattoreita
  `127.0.0.1:9099` (Auth) ja `127.0.0.1:8080` (Firestore).
- Projekti on synteettinen `demo-taival-integration`, ei `taival-dev`.
- Testikäyttäjät ja salasanat ovat **ainoastaan emulaattoria** varten.
- Sovellus käynnistyy `TAIVAL_EVENT_BACKEND=firestore-emulator-readonly`
  ja `TAIVAL_USE_LOCAL_EMULATORS=true` -lipuilla.
- Testi ei muuta eikä siirrä oikeita kalenteritapahtumia. Kirjoitustoiminnot
  pysyvät estettyinä.
- Käynnistys käynnistää paikallisen Flutter-web-palvelimen porttiin 7357.
- Testi avaa kolme Playwright-kontekstia samassa headless Chrome -prosessissa,
  ei kolmea fyysistä tai eri tietokoneen selainta.

## Suoritus Windows 11 / PowerShell

Varmista Chrome-selaimen olevan asennettu. Testi käyttää Playwrightin
`channel: 'chrome'` -asetusta; se ei käytä ChromeDriveria eikä edellytä
Playwrightin erillisen Chromium-selaimen lataamista.

```powershell
git status
git pull --ff-only origin feat/event-backend-integration
npm.cmd install
node --check scripts/test_two_browser_sessions.mjs
flutter analyze
npm.cmd run test:browser:sessions
```

**Tärkeää:** `npm.cmd install` päivittää `package-lock.json`-tiedoston,
koska uusi kehitysriippuvuus `playwright-core` on lisätty `package.json`:iin.
Tarkista lukkotiedoston diff ja commitoi se samaan kehityshaaraan sen jälkeen,
kun asennus on onnistunut.

`npm.cmd run test:browser:sessions` käynnistää emulaattorit, luo kolme
synteettistä käyttäjää, alustaa kahden hyväksytyn UID:n luettelon,
käynnistää Flutter-web-palvelimen ja suorittaa Chrome-testin.

**Testiä ei ole vielä vahvistettu paikallisella Chrome-ajolla.**
Jos Flutter Webin semantiikkakerros tai Playwrightin näkymäselektorit
eivät löydä tekstikenttiä, lähetä virhe lokina; älä muuta testiä niin,
että näkyviin tullut kalenteri tulkittaisiin käyttöoikeuden todistukseksi.

## Lisäksi vaadittavat testit ennen PR #58:n hyväksyntää

```powershell
npm.cmd run test:firestore:integration
npm.cmd run test:rules
flutter test
flutter build web
git diff --check
git status
```

Älä julkaise Firebaseen, ota pilveen kirjoittamista käyttöön tai yhdistä
PR #58:aa `main`-haaraan, ennen kuin käyttöliittymä-, tietoturva- ja
välimuistiasiat on katselmoitu.

## Portin 7357 varaustilanteen ratkaiseminen

Jos saat `errno = 10048` tai testiskriptin ilmoituksen
`Port 7357 is unavailable`, aiempi Flutter-web-prosessi voi olla yhä
käynnissä. Testiskripti kieltäytyy nyt jatkamasta vanhaan palvelimeen,
mikä estää väärän testituloksen. Selvitä Windows PowerShellissä prosessi:

```powershell
Get-NetTCPConnection -LocalPort 7357 -State Listen |
  Select-Object LocalAddress, LocalPort, OwningProcess

Get-NetTCPConnection -LocalPort 7357 -State Listen |
  ForEach-Object { Get-CimInstance Win32_Process -Filter "ProcessId=$($_.OwningProcess)" |
    Select-Object ProcessId, Name, CommandLine }
```

Jos kyseessä on selvästi tämän testin aiemmasta ajosta jäänyt
Flutter/Dart-palvelin, sulje kyseinen prosessi tunnistetun PID:n perusteella,
esimerkiksi `Stop-Process -Id <PID>`. Älä sulje tuntemattomia prosesseja.
Uusi testiversio odottaa nimenomaan itse käynnistämänsä Flutter-prosessin
valmistumisviestiä ja sulkee Windowsissa koko käynnistämänsä aliprosessipuun.

Portin varaus on **testiympäristön vika**, ei todiste siitä, että
kirjautumissuojaus olisi epäonnistunut tai onnistunut.
