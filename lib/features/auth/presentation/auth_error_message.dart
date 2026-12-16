import '../data/auth_failure.dart';

/// Muuntaa sovelluksen tunnistautumisvirheet
/// käyttäjälle ymmärrettäviksi suomenkielisiksi viesteiksi.
String authErrorMessage(AuthFailureCode code) {
  return switch (code) {
    AuthFailureCode.invalidEmail => 'Sähköpostiosoite on virheellinen.',

    AuthFailureCode.invalidCredentials =>
      'Sähköposti tai salasana on virheellinen.',

    AuthFailureCode.emailAlreadyInUse => 'Sähköpostiosoite on jo käytössä.',

    AuthFailureCode.weakPassword => 'Salasana on liian heikko.',

    AuthFailureCode.userDisabled => 'Käyttäjätili on poistettu käytöstä.',

    AuthFailureCode.tooManyRequests =>
      'Liian monta yritystä. Yritä myöhemmin uudelleen.',

    AuthFailureCode.networkUnavailable =>
      'Verkkoyhteydessä on ongelma. Yritä uudelleen.',

    AuthFailureCode.operationNotAllowed =>
      'Tämä kirjautumistapa ei ole käytettävissä.',

    AuthFailureCode.unknown => 'Tapahtui odottamaton virhe. Yritä uudelleen.',
  };
}
