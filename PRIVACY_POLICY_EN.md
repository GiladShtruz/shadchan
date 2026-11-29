# Privacy Policy — Shadchan

Last updated: November 8, 2026

This policy applies to the **Shadchan** application and its information website. The Application is developed and operated by Gilad Shtruzman ("we"), the controller of the processing described here. Privacy contact: **giladsh22@gmail.com**.

## In brief

An account is required, and the database belongs to the account: it is stored in Firebase under the account's identifier, opens on every device signed in to that account and stays in sync between them. A copy is also kept on the device so the Application keeps working offline. The Application contains no advertising, cookies or advertising tracking, and we do not sell personal information. To improve the Application we measure *what* is done in it (for example how many friends were added or ideas opened), never *about whom* — see section 9A; this can be switched off in the settings.

## 1. Information processed

### Your account

You can sign in with Google, with Apple on supported Apple devices, or with an email address and password. Firebase Authentication processes the account identifier, sign-in provider, email address and basic profile details supplied by the provider. Passwords for email accounts are handled by Firebase and are not visible to us. For security and abuse prevention, Firebase may also process IP addresses, user-agent strings and sign-in logs. Before sign-in or after sign-out, the Application may create a temporary technical anonymous Firebase identifier; it holds no database and cannot pass the sign-in gate.

### Matchmaking database

You may enter information about yourself and other people, including names, gender, age, religious style, city, telephone number, contact people, how you know them, photographs, private notes, preferences, reminders, match ideas and their handling history. People in your database do not become users and are not automatically notified.

### Contacts and photographs

- Contact import displays names and phone numbers on the device and adds only the contacts you select. The candidate list may be cached locally for speed.
- On Android the contact's "favourite" flag is also read, so favourites appear at the top of the import list. It is used only for local sorting and is never uploaded.
- Selecting a photograph opens the system media picker. Google ML Kit face detection is used entirely on-device to help crop the image; neither the image nor face-detection output is sent to ML Kit in the cloud.
- Content shared into the Application from another app is copied temporarily and added to the database only after an explicit choice.

### Reminders and files

Reminders are shown inside the app; they are not sent as notifications. Exporting JSON or Excel, sharing a card, or opening a backup file happens at your direction. A copy delivered to another app or stored outside Shadchan is under your control.

## 2. Purposes

Information is used to operate the Application: database management, match ideas, search and filtering, reminders, imports and sharing you request, keeping the database in the account and in sync across devices, community features, support, security and abuse prevention. We do not use it for advertising, marketing, commercial profiling or automated decisions with legal effect, and we do not send marketing communications.

## 3. The database in the account and on the device

The database belongs to the account. Under `users/{uid}` in Cloud Firestore and Cloud Storage the Application stores people, ideas, notes and voice recordings, activity and status history, tags, reminders and notices, the profile, settings and photographs. Every device signed in to the same account shows the same database, and a change on one device reaches the others. Server-side rules restrict the database to the account itself, or both spouses after an explicit couple connection; the Application has no administrator screen or cross-account database search. For technical support only, each device reports separately (`accountHealth/{uid}`) the account identifier, email address, sign-in methods, record counts on the device, whether moving the database into the account completed and was verified, the latest sync times and error codes, and for the phone's contacts only numbers (how many contacts were read and how many were suitable), the permission state and the error type if a read failed — never the contents of any record and never a contact. Support administrators also see an aggregate of these figures across devices, to spot a fault in a new version. The report is visible only to the account itself and to support administrators, and is deleted with the account. When two devices edit the same record at almost the same moment, the version not chosen is kept in the account itself (`syncConflicts`) rather than discarded. Before a local database is first moved into an account, a temporary copy is kept on the device only, and deleted once the move is verified or after 30 days.

A copy of the database is also kept on the device (Hive and local files) so the Application works offline; changes made offline are sent to the account when the connection returns. A database that previously existed only on a device is moved once, automatically, into the account the device is signed in to.

Signing out removes the device's copy so the next person to sign in sees only their own database. The database stays in the account and returns on every sign-in. Different accounts are never merged: each account is a separate database.

## 4. Gemini-assisted import

Only when you start an AI-assisted import, text extracted from an Excel file, chat backup or profile card is sent to Gemini through Firebase AI Logic and Vertex AI at a global endpoint. It may contain names, ages, telephone numbers and other content in the selected file. Photographs are not sent to the model in this flow. Parsed results are shown for review and written only after acceptance.

Use is governed by the Google Cloud and Generative AI service terms. Google states that it will not use customer data to train or fine-tune AI/ML models without permission or instruction, but may process or retain data as needed for security, abuse monitoring, operation or caching under its settings and terms. If you do not want to send text to a model, use the manual and non-AI import paths.

## 4A. The personal card and access by friends

Someone who signs in as a single person may write a personal card about themselves and manage it themselves. The card is stored in Cloud Firestore under `personalCards/{uid}` and its photographs in Cloud Storage. It contains what the owner filled in: name, gender, date of birth, religious style, city, region, marital status, height, the card text, up to four photographs, tags chosen from the shared list (up to 12) and a status. To improve the list of tags, the server counts how many cards chose each tag — a number only, without knowing who chose it. All content in this card is intended for sharing for matchmaking. The phone number is not part of the card.

- **Separate private content:** "What I am looking for" may contain free text and one recording up to ten minutes, together or separately. Imported audio is copied into Shadchan and stored in the account separately from the shareable card. Its permission is independent and is never granted automatically with card access. Approved matchmakers see the current version; the Application offers them no sharing or export tool for this content. Owners may share their own recording. Revocation removes the private block without changing the matchmaker’s notes.
- **Who sees the card:** only its owner and matchmakers the owner approved. Access is checked on the server, in Firebase Security Rules, not only in the Application. Access covers the whole card and can be withdrawn, or the card hidden from a particular matchmaker, at any time — to them it looks as if there is no card. Access requests can also be switched off altogether; the owner can still give friends access on their own initiative.
- **Your number:** so that friends can recognise you, a hash of the phone number you entered is stored with your name and whether you have a card or match. Numbers can be looked up one at a time; the list cannot be read out. A hash of a phone number is not a strong secret — it hides the number from reading, not from a determined attempt.
- **The owner's contacts:** only if the owner grants contacts access, hashes of the numbers in their contacts are sent to the server — no names and no numbers. The server uses them to find which friends match, and to verify that a matchmaker requesting access is saved in the owner's contacts. The list is replaced on every update and is visible only to the server's rules.
- **A matchmaker's database:** while you are signed in as a matchmaker, hashes of the phone numbers of the friends in your database are sent to the server — no names and no numbers. The server uses them only to tell you when a friend in your database writes a personal card of their own, so that you can ask them for access. No other user can read them; they are replaced on every update and erased with the account.
- **Matchmakers you know:** if you are a matchmaker and granted contacts access, the server uses the same hashes to find which of your contacts matchmake in the Application and lists them on "שדכנים שאני מכיר" (matchmakers I know) and in the "שדכנים שותפים" row on the home page: name, public photo if one was published, matchmaker rank and when they were last active. The size of their database, the number of cards shared and their couples and weddings (only if they appear under their own name in the community figures) are shown only while the two of you share something. Only people saved in your phone appear, and no phone numbers are shown; the WhatsApp button uses the number already saved in your phone and never sends it to the server. There is no "friend request" — you may only ask a matchmaker to share with you, and they decide. When a contact of yours recently joined as a matchmaker, you are notified. A matchmaker can be hidden from the home page without being blocked.
- **Sharing cards between matchmakers:** each matchmaker decides separately, for each other matchmaker they know, what to share with them — the whole database, selected people, or everything except some — and sharing with one never affects another. The decision is recorded on the server (`matchmakerShares`): the two account ids, their names, the way of sharing and the number of cards — not the cards themselves. Only complete cards — a photo and text — are shared, and each shared card is stored on the server once (`networkCards`) with the list of matchmakers allowed to see it, carrying only the card's details: name, gender, age, city, region, religious style, height, marital status, the card text, "what they are looking for", tags and photographs, plus a one-way hash of the phone number so duplicates can be recognised without revealing the number. **The phone number, private notes, the go-between and reminders are never shared.** Cards are view only and visible only to the matchmakers chosen; they are loaded page by page, never as a whole database, and photos are delivered through the server after the permission is checked and are never available by link. Changing or stopping a share removes access to the cards at once, and the other side is notified of a stop. No card is opened for sharing by itself when the app is updated. The card of a single who manages their own personal card is shared only while the general setting in their personal area, "the matchmakers I approved may show my card to the matchmakers they know", is on — it is on by default and the single can turn it off at any time; turning it off removes the card at once from every outside matchmaker's pool (the matchmakers the single approved keep it, and ideas already opened remain). A matchmaker who only views a card cannot pass it on; only the card's holder may send a single card to another matchmaker in the chat (`sentCards`), to the same extent. A matchmaker may offer another matchmaker an idea with a candidate from their own database for a card shared with them; the offer carries the candidate's card details to the same extent, the receiving matchmaker approves or declines, and approving opens the idea for both at once. An opened idea has one shared record on the server (`ideaProposals`) holding its status, which side was asked and who updated it last, so a change by one side appears for the other; each matchmaker's private notes are not shared. Each side keeps a copy of the other side's card to continue handling it, even if sharing stops later.
- **Chat:** every two users with a tie in the app — a single and the matchmakers who see or asked to see their card, matchmakers who know or share with each other, and spouses in a couple space — have one permanent conversation (`chats`), whatever their roles. Messages — text, voice messages, photos from the gallery, cards and ideas — are stored on the server, and recordings and photos are stored in Cloud Storage under the conversation (`chats/{conversation id}/`); all of it is visible only to the two sides, together with read marks and the number of unread messages. A push notification is sent for a new message (it can be turned off in the notification settings). A matchmaker may send a single who approved them a candidate's card ("I have an idea for you"); the card is viewed inside the app only, and the answer — approval, decline and a reason if one was written — is stored on the message and visible only to the two sides. Small system lines about shared ideas (approved, moved to waiting, closed) are written in the conversation without a notification. When a request such as "open an idea between … and …" is written in the chat and the names cannot be recognised on the device, only that sentence (no card or database detail) is sent to Gemini to pick out the two names. A conversation that was started remains even if card access or sharing stops — only the permissions on the card itself change, and a card whose access was removed is no longer shown. Conversations, shared cards and offers are erased with the account.
- **On the matchmaker's device:** an approved matchmaker's device keeps the card's details and photographs so the matchmaker can work with and share them like any card. Notes, ideas and information the matchmaker wrote themselves — including changes they make to their own copy of the card and its status — stay in the matchmaker’s database and never reach the card owner. In an explicitly connected couple workspace they are shared with that matchmaker’s spouse as described below. Updates flow one way: changes the owner makes reach the approved matchmakers. When access is withdrawn or the card is deleted, the details and photographs received from it are removed from the matchmaker's device and the matchmaker's earlier version is restored.
- **Deleting the card:** removes the card only, not the account. The card is kept flagged as deleted so it can be restored, and matchmakers stop seeing it at once. It is erased completely with account deletion.
- **Notifications and activity:** a push notification reaches the phone only for a new chat message, through Firebase Cloud Messaging; a device notification token is stored for this. All other activity — access requests, approvals or declines, a friend's card, an engagement, a Hebrew birthday, database sharing, an idea offered by a matchmaker and its answer, a contact who joined as a matchmaker — is written by server functions (Cloud Functions) to the account as an in-app event and shown only inside the app ("what's new" and the place it concerns), with no notification to the phone. When "what's new" and the ideas page were last viewed, and which ideas were opened, are also kept so that what is new is marked the same on every device of the account. Ordinary changes to a card write no automatic notice.
- **Invitations:** a matchmaker's invitation to create a card still requires the owner's approval. A card owner may also personally invite a friend to match for them by entering the recipient's email and granting shareable-card access in advance. The email and invitation identifiers are stored on the server; redemption requires that same verified email. Links expire after 30 days and may be cancelled. Forwarding a link does not transfer permission. Private wishes and permission for a spouse are never included automatically.
- **Friend discovery:** the "my friends who matchmake in Shadchan" list, and the notice that one of them joined, include users who matchmake in the app and whose number is saved in the contacts you uploaded with consent. Single friends who keep a personal card are shown only when both people have saved each other, and only by name and presence, never card details or card photos. Suggested matchmakers may show their publicly shared profile photo, database size and last activity time. Hiding a suggestion is independent from blocking or withdrawing permission.
- **Edits and reminders:** card and status edits synchronize quietly to authorized recipients. Only the latest status-change time is shown, without a new journal entry for each change. An explicit owner action may send a generic card-update reminder at most once per 30 days; the notification never specifies what changed. Edit, review and reminder timestamps support quarterly review reminders and the rate limit. Confirming that a card is current does not change its status timestamp.
- **Community news:** administrators may publish text and images in the personal area and send them to the in-app inbox. Inbox notices remain available without device push permission. Community figures are anonymous counts, never a public roster of card owners.

## 4B. Couple space

Spouses may open a couple space through an invitation and the explicit approval of both. Each keeps their own personal account, personal database and their own device's address book; no database is merged, moved or copied into the other's account. While the space is open, each can view the other's database — view only: the card details relevant to matchmaking, up to three photos per friend, tags and what the friend is looking for. For this, those details are stored on the server (`partnerCards/{uid}`) and are visible to the spouse only. Personal notes, history, reminders, phone numbers and device contacts are never shared. An idea opened between a friend of each is shared by both, each remaining responsible for their own friend. Spouses can talk in a couple chat.

A personal card a single shared with a matchmaker may also be visible, view only, to that matchmaker's spouse within the couple space; this is not public sharing and does not allow passing the card on, and revoking the matchmaker's access removes it from the spouse too. Either spouse may end the space at any time: mutual access closes immediately, the details published for the spouse are deleted from the server, each database stays as it was, and ideas already opened remain with both.

Earlier versions offered a "couple workspace" that merged two databases into one shared account. Anyone still in one can separate it: each side receives the people they contributed, while cross-source ideas and their history remain on both sides. A recovery copy of the merge is kept on the server for up to 30 days and is not accessible to other users.

## 5. Community and public profile

An account may have a community document with period activity counters: points, friends, ideas, couples dating and engagements. Other signed-in users read those counters to produce community totals and the leaderboard.

If you choose to appear by name, the following details about **you only** may also be visible: profile name, profile picture, short introduction, answers you chose to share, a community benefit and a WhatsApp number you entered voluntarily. Treat them as visible to every signed-in user. You can hide the named profile, stop community publishing or erase the community document from "Privacy and my database". Hiding is mutual: whoever hides themselves from the community is not shown the activity of the community or of other matchmakers in the app.

No name, phone number, note or photograph of a person in your matchmaking database is written to the community member document.

## 6. Engagement announcements and congratulations

When an idea is marked as a wedding, a temporary community announcement contains a timestamp, the matchmaker's account identifier and a random idea identifier meaningless without their local database. It contains no name, photograph, age or other detail about the couple. The matchmaker's own name is added only after separate consent. It is displayed for up to one week and intended for Firestore TTL deletion after a retention period of no more than 28 days.

Another user may send a "Mazal tov" message. It contains sender and recipient identifiers, the sender's name if published, the idea identifier and the message text. Only sender and recipient may read it. It is deleted after delivery to the local journal and is intended for TTL deletion after no more than 90 days.

## 7. Community tips

If you submit a tip, its text, your profile name, account identifier and review status are stored. Approved tips are visible to signed-in users. Support administrators review, approve or reject them. Your tips are deleted when your account is deleted.

## 8. Support requests

If you send a problem or idea, we store the text, request type, your name and account identifier, device model, operating system, app version, submission time and any image you attach. Replies from you and the Shadchan team are kept in a thread. Only you and authorised support administrators can read the request and thread.

Support correspondence is retained while needed to handle the request, document a defect, secure the service and prevent abuse. It is not deleted automatically with the account; this is also stated in the deletion confirmation. You may request earlier deletion at **giladsh22@gmail.com**, subject to any legal retention requirement.

## 9. App Check and service security

Firebase App Check sends attestation material and tokens to Google or Apple to verify genuine installations. Firebase states that App Check does not retain attestation material; tokens are time-limited, and tokens used with replay protection may be kept for up to 30 days. App Check is not used to identify database content.

## 9A. Usage measurement to improve the Application

The Application uses Google Analytics for Firebase to understand how it is used — for example where people get stuck adding friends, how many come back after a week, and which features are barely used.

- **What is sent:** the name of the action taken (e.g. "friend added", "idea opened", "contacts permission granted"), general codes (which screen, which source), counts in bands (e.g. "10–24 friends in the database"), the type of user (matchmaker/single), the app version, general device data (operating system, model, language, approximate country) and the type of an error that occurred (without its message).
- **What is never sent:** names, phone numbers, email addresses, card text, notes, recordings, photos, messages, religious style, age or any other detail about the people in the database. The rule is enforced in code: a parameter that is not a number or a short English code never leaves the device.
- **Identification:** measurement is tied to the account's internal identifier (not its email), so use can be understood over time and across devices. The device advertising identifier (Advertising ID / IDFA), Google Signals and ad personalisation are switched off, and the data is not used for advertising.
- **Retention:** user-level event data is kept for the shortest period the service allows (two months); after that only aggregate reports remain.
- **Operational monitoring on the Application's own server:** the same events (a screen opened, an action started/completed/failed, how long it took, load times, the type of an error) are also kept in the Application's Firebase, with the app version, the kind of device (Android/iOS), the kind of user (single, matchmaker or both) and the account identifier — to learn which parts of the Application are useful, find faults and keep costs in check. Operational counters are kept too: database reads and writes, files uploaded and downloaded and their size, the size of the account's photos and recordings, and calls to the server. For each use of artificial intelligence only the feature, the model, the number of text units (tokens) sent and received, the response time and success/failure are kept — never the text itself. Events are sent in batches, folded into one daily summary per account and deleted; the summaries are deleted with the account.
- **Access:** only the Application's authorised administrators. Administrators can see per-account summaries (activity, feature use, estimated cost) for operation, support and spotting abnormal use — but never the contents of cards, notes, chats, recordings or the text sent to artificial intelligence.
- **Opting out:** Settings → Privacy, the switch "שליחת נתוני שימוש לשיפור האפליקציה" (send usage data to improve the app). Turning it off stops sending from every device on the account and resets the measurement identifier on the device; signing out resets it too. With the switch off, only the cost data of artificial-intelligence use and the operational counters are still kept, as they are needed to keep the service sustainable.
- Nothing is sent from development and test builds, and administrators' accounts are marked and excluded.

## 10. Information website

The static website on Firebase Hosting has no accounts, forms, cookies, advertising or analytics. Firebase Hosting and Google may process technical connection information, such as IP address and user-agent, to deliver pages, secure the service and prevent abuse under Google's terms.

**Tags:** tags you put on friends are an internal tool — they stay in your account's database and are not part of any card. For "community inspiration" only the list of general tag *words* in use is sent (not linked to any person, and excluding tags that look like the name of a place, institution, unit or group). Nobody but you can read your list; the service counts how many different matchmakers use each word and shows a word to others only once at least three use it — without revealing who. Nothing is sent in private mode, and the list is deleted with the account.

## 11. Permissions

The Application may request contacts, photos/media, the microphone and notifications only when the related feature is used. The microphone is used for voice notes about a friend or a recording in "what I am looking for"; recordings (including ones shared into the Application from WhatsApp) are kept in the account's database like other notes and are shared only according to the couple-workspace and private-content permissions described above; they are deleted with the note or removal of the private recording. For the personal card, contacts are needed only to find friends who match and to give or request access; the rest of the Application works without that permission. You may revoke a permission in device settings, although the dependent feature may stop working.

## 12. Providers and international transfers

The Application uses Google's Firebase Authentication, Cloud Firestore, Cloud Storage, Cloud Functions, Firebase Cloud Messaging, Firebase App Check, Google Analytics for Firebase, Firebase AI Logic/Vertex AI and Firebase Hosting; Google Sign-In, Google ML Kit and store services; and Sign in with Apple on Apple devices. Each provider has its own terms and privacy policy.

Information may be processed outside your country. Firebase Authentication operates from US data centres; global and AI services may process data in other locations. Where required, we rely on Google data-processing agreements and transfer mechanisms and other lawful safeguards.

## 13. Retention and erasure

- Local data remains until you delete it, delete the account or uninstall the Application.
- The account's database remains until the account is deleted. Uninstalling or signing out does not erase it.
- A deleted account is kept for 30 days, during which it can be restored, and is then erased permanently.
- Community data can be erased immediately from the privacy screen.
- Engagement records and congratulations follow section 6.
- Your tips are erased with the account.
- A deleted personal card is kept flagged as deleted until restored or until account deletion. Contact and database hashes are replaced on every update and erased with the account. Notices in the account remain until you remove them or the account.
- Support correspondence follows section 8.
- Usage-measurement data is kept as described in section 9A.
- Firebase Authentication may keep logged IP addresses for a few weeks. Firebase states that after user deletion, Authentication data is removed from live and backup systems within 180 days.

## 14. Account deletion

You can delete the account inside the Application: **My profile → My account → Delete account**. The Application asks you to reauthenticate with Apple, Google or your password. For an Apple-linked account, it obtains a fresh authorization code and sends it to Firebase to revoke Apple tokens.

On request, community data and the public avatar are removed immediately, the personal card is flagged as deleted, the account is signed out and the device's copy is cleared. The account and its database are kept for 30 days: signing in during that period offers to restore the account in full, or to delete it permanently at once. After 30 days the server permanently erases the Firebase user, the database, photographs and recordings, the personal card and its photographs, access grants, the phone, contact and database hashes, notices, community data, engagement announcements, pending congratulations and tips. Permanent deletion cannot be undone. Support correspondence follows section 8, and exported files or information shared outside the Application remain outside our control.

If you no longer have access to the Application, request deletion at **giladsh22@gmail.com**. We will verify ownership first.

## 15. Rights and legal bases

Depending on applicable law, processing necessary to run the account and Application is based on performance of the service; permissions, AI and voluntary publication rely on consent; and security, support and community operations may rely on legitimate interests. You may have rights of access, correction, erasure, restriction, objection, portability and withdrawal of consent, and the right to complain to a supervisory authority. We do not sell or "share" personal information for cross-context behavioural advertising under the CCPA/CPRA.

You are responsible for information about other people that you enter, including having a lawful basis to keep and share it. Use the Application as you would want someone to use information about you.

## 16. Children

The Application is not intended for children under 16, or a higher age required by local law, and we do not knowingly collect information from children.

## 17. Security

We use operating-system protections, Firebase Security Rules, uid separation, App Check and encrypted transport. No system is completely secure. You are also responsible for securing the device, sign-in provider account and exported files.

## 18. Changes and contact

A material change will carry a new update date and be presented where required. For questions, rights requests or deletion requests: **Gilad Shtruzman — giladsh22@gmail.com**.

If the English translation differs from the Hebrew policy, the Hebrew policy prevails.
