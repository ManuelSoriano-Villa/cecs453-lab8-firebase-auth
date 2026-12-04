# Lab 8 – Firebase Authentication (CECS 453)

Flutter app with global login through Firebase Authentication.

| Screen | What it does |
|---|---|
| **Register** | Create an account with email and password (with confirm-password), or **Register with Google** |
| **Login** | Email/password or **Sign in with Google**, a **Forgot Password?** link, a **Register** link and a **Sign out** link |
| **Forgot Password** | Sends a Firebase password-reset email |
| **Home** | Shows the signed-in user (email, provider, UID, last sign-in), **Change Password** for email users, and **Log off** |

**Global login.** `AuthRepository` (a `ChangeNotifier`) listens to
`FirebaseAuth.authStateChanges()` and is provided to the whole app with
`ChangeNotifierProvider` in `main.dart`. `RootGate` watches it and shows Login or Home.
Firebase saves the session on the device, so closing and reopening the app keeps the user
logged in. At startup the saved session's token is refreshed. If the password was changed
or reset somewhere else, Firebase rejects the old session and the app goes back to Login.

```
lib/
  main.dart                     Firebase.initializeApp + ChangeNotifierProvider
  auth/auth_repository.dart     global auth state, email/Google/reset/change-password
  screens/root_gate.dart        Login vs Home switch
  screens/login_page.dart
  screens/register_page.dart
  screens/forgot_password_page.dart
  screens/home_page.dart        includes Change Password dialog
  widgets/auth_widgets.dart     validators, buttons
```

## Firebase setup (one time)

1. Go to https://console.firebase.google.com, then **Add project**. Google Analytics is optional.
2. **Add app**, then **Android**:
   * Package name: `edu.csulb.cecs453.firebase_auth_lab`
   * Debug signing certificate **SHA-1**. Google Sign-In needs it. Get it with:
     ```
     cd android
     ./gradlew signingReport
     ```
     Copy the `SHA1` from the `debug` variant. You can also use
     `keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android`.
3. Download **google-services.json** and put it in `android/app/google-services.json`.
4. **Authentication**, then **Sign-in method**. Enable:
   * **Email/Password**
   * **Google** (pick a support email, then Save)
5. If you enabled Google *after* downloading the JSON, download `google-services.json`
   again so it has the OAuth web client ID.
6. Run it:
   ```
   flutter pub get
   flutter run
   ```

Use an emulator image **with Google Play** for Google sign-in, and sign in to a Google
account on the device.

## Demo script (< 4 min)

1. Launch, then the Login screen. Tap **Register**, create `you@example.com` with a password. You land on Home.
2. **Log off**, which returns to Login.
3. **Sign in with Google**. Home shows "Signed in with: Google". Log off.
4. Login with email. **Close the app** (swipe it away) and reopen it. You are still on Home (global login).
5. Log off. Tap **Forgot Password?**, enter the email, then **Send Reset Link**. Open the email, set a new password.
   (Or on Home use **Change Password**.)
6. **Close and rerun the app**. Log in with the **old** password, which fails ("Incorrect email or password"). Log in with the **new** password, which goes to Home.
