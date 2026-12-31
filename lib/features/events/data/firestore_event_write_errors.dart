/// Tapahtuma on jo olemassa; luonti ei korvaa sitä.
class FirestoreEventAlreadyExistsException extends StateError {
  FirestoreEventAlreadyExistsException(String id)
      : super('Firestore event already exists: $id');
}

/// Päivitettävää tai poistettavaa tapahtumaa ei löydy.
class FirestoreEventNotFoundException extends StateError {
  FirestoreEventNotFoundException(String id)
      : super('Firestore event not found: $id');
}

/// Tapahtumaa on muutettu sen jälkeen, kun käyttäjä avasi sen.
class FirestoreEventConflictException extends StateError {
  FirestoreEventConflictException(String id, int expected, int actual)
      : super(
          'Firestore event conflict for $id: '
          'expected revision $expected but found $actual.',
        );
}
