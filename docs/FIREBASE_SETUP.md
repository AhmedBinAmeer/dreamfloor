# Firebase setup (one time)

In the [Firebase console](https://console.firebase.google.com):

1. Create a project (Google Analytics is not needed).
2. **Authentication** > Get started > Sign-in method > enable **Email/Password**.
3. **Firestore Database** > Create database > production mode.
4. In Firestore, open the **Rules** tab, paste the contents of `firestore.rules`
   and press Publish.

Then in a terminal, inside the project folder:

```
firebase login
dart pub global activate flutterfire_cli
dart pub global run flutterfire_cli:flutterfire configure --platforms=android
```

Pick the project you created. This replaces `lib/firebase_options.dart` with its
keys and adds `android/app/google-services.json`.

Run the app with `flutter run` and create an account.
