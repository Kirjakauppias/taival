import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/auth_repository.dart';
import '../../models/app_user.dart';

/// Kuvaa Taivalin tunnistautumisistunnon tilaa.
enum AuthSessionStatus { initializing, signedOut, signedIn, unavailable, error }

/// Seuraa kirjautumistilaa ja ilmoittaa muutoksista.
///
/// Ei käytä Firebase SDK:ta suoraan.
/// Tiedot saadaan AuthRepository-rajapinnan kautta.
class AuthController extends ChangeNotifier {
  /// Luo toimivan istunnonhallinnan.
  ///
  /// Käytetään, kun Firebase on alustettu onnistuneesti.
  AuthController({required AuthRepository authRepository})
    : _repository = authRepository,
      _status = AuthSessionStatus.initializing {
    _startListening();
  }

  /// Luo ohjaimen tilanteeseen, jossa Firebase ei ole käytettävissä.
  ///
  /// Tämä konstruktori ei tarvitse AuthRepository-oliota.
  AuthController.unavailable()
    : _repository = null,
      _status = AuthSessionStatus.unavailable;

  final AuthRepository? _repository;

  AuthSessionStatus _status;
  AppUser? _user;
  String? _errorMessage;

  StreamSubscription<AppUser?>? _subscription;

  bool _isDisposed = false;

  // Auttaa tunnistamaan vanhentuneet stream-kuuntelijat.
  int _listenGeneration = 0;

  /// Nykyinen istunnon tila.
  AuthSessionStatus get status => _status;

  /// Nykyinen käyttäjä, jos istunto on vahvistettu.
  AppUser? get user => _user;

  /// Turvallinen virheilmoitus käyttäjälle.
  String? get errorMessage => _errorMessage;

  /// Onko käyttäjä kirjautunut?
  bool get isSignedIn => _status == AuthSessionStatus.signedIn && _user != null;

  /// Onko kirjautumistilan selvittäminen kesken?
  bool get isInitializing => _status == AuthSessionStatus.initializing;

  /// Onko tunnistautumispalvelu käytettävissä?
  bool get isAvailable => _status != AuthSessionStatus.unavailable;

  /// Aloittaa AuthRepositoryn tapahtumien seuraamisen.
  void _startListening() {
    final repository = _repository;

    if (repository == null || _isDisposed) {
      return;
    }

    // Jokainen uusi kuuntelu saa oman tunnisteensa.
    final generation = ++_listenGeneration;

    try {
      _subscription = repository.authStateChanges().listen(
        (user) {
          if (!_isCurrentListener(generation)) {
            return;
          }

          // Null tarkoittaa kirjautumatonta käyttäjää.
          _updateState(
            status: user == null
                ? AuthSessionStatus.signedOut
                : AuthSessionStatus.signedIn,
            user: user,
          );
        },

        onError: (Object error, StackTrace stackTrace) {
          if (!_isCurrentListener(generation)) {
            return;
          }

          // Emme näytä virheen teknisiä tietoja käyttäjälle.
          _updateState(
            status: AuthSessionStatus.error,
            errorMessage:
                'Kirjautumistilan seuranta epäonnistui. '
                'Yritä uudelleen.',
          );
        },

        onDone: () {
          if (!_isCurrentListener(generation)) {
            return;
          }

          // Istunnon seurannan odottamaton päättyminen.
          _updateState(
            status: AuthSessionStatus.error,
            errorMessage:
                'Kirjautumistilan seuranta keskeytyi. '
                'Yritä uudelleen.',
          );
        },
      );
    } catch (_) {
      // Käsittelee myös mahdollisen synkronisen virheen,
      // joka tapahtuu stream-kuuntelun käynnistyksessä.
      if (_isCurrentListener(generation)) {
        _updateState(
          status: AuthSessionStatus.error,
          errorMessage:
              'Kirjautumistilan seuranta epäonnistui. '
              'Yritä uudelleen.',
        );
      }
    }
  }

  /// Varmistaa, että tapahtuma kuuluu aktiiviselle kuuntelijalle.
  bool _isCurrentListener(int generation) {
    return !_isDisposed && generation == _listenGeneration;
  }

  /// Päivittää tilan ja ilmoittaa muutoksesta.
  void _updateState({
    required AuthSessionStatus status,
    AppUser? user,
    String? errorMessage,
  }) {
    if (_isDisposed) {
      return;
    }

    // Turhia ilmoituksia ei lähetetä.
    if (_status == status && _user == user && _errorMessage == errorMessage) {
      return;
    }

    _status = status;
    _user = user;
    _errorMessage = errorMessage;

    notifyListeners();
  }

  /// Yrittää aloittaa epäonnistuneen seurannan uudelleen.
  Future<void> retry() async {
    if (_isDisposed ||
        _repository == null ||
        _status != AuthSessionStatus.error) {
      return;
    }

    // Mitätöidään vanha kuuntelija heti.
    final generation = ++_listenGeneration;

    final previousSubscription = _subscription;
    _subscription = null;

    _updateState(status: AuthSessionStatus.initializing);

    try {
      // Odotetaan vanhan kuuntelun resurssien vapautumista.
      await previousSubscription?.cancel();
    } catch (_) {
      if (_isCurrentListener(generation)) {
        _updateState(
          status: AuthSessionStatus.error,
          errorMessage:
              'Kirjautumistilan seuranta epäonnistui. '
              'Yritä uudelleen.',
        );
      }

      return;
    }

    // Ohjain on voitu poistaa odottamisen aikana.
    if (!_isCurrentListener(generation)) {
      return;
    }

    _startListening();
  }

  @override
  void dispose() {
    _isDisposed = true;

    // Vanhat tapahtumat eivät enää saa muuttaa tilaa.
    _listenGeneration++;

    final subscription = _subscription;
    _subscription = null;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
