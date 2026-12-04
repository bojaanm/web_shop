# Topli dom – Flutter web shop + Firebase

## Postavljanje (jednom)
1. `firebase login` i `dart pub global activate flutterfire_cli`
2. Napravi Firebase projekat; u konzoli uključi: **Firestore**, **Authentication → Google**, **Hosting**.
3. U ovom folderu: `flutter create . --platforms web` pa `flutterfire configure` (generiše `lib/firebase_options.dart`).
4. `flutter pub get`
5. `firebase init` (odaberi postojeće firebase.json) ili samo: `firebase deploy --only firestore:rules`
6. Prvi admin: prijavi se Google-om na `/admin`, kopiraj prikazani UID i u Firestore napravi dokument `admins/<UID>` (bilo koje polje).
7. Dodaj artikle kroz Admin panel → Artikli.

## E-mail potvrde
Instaliraj Firebase ekstenziju **Trigger Email from Firestore** (kolekcija: `mail`) i podesi SMTP (npr. Brevo/SendGrid/Gmail app password).
Aplikacija upisuje dokumente u `mail`, ekstenzija šalje poruke.

## Deploy
```
flutter build web --release
firebase deploy --only hosting
```
Napomena: Firestore pravila dozvoljavaju gostima kreiranje `mail` dokumenata; za produkciju je sigurnije slati mailove iz Cloud Function.
