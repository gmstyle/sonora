// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Sonora';

  @override
  String get home => 'Home';

  @override
  String get search => 'Cerca';

  @override
  String get settingsLabel => 'Impostazioni';

  @override
  String get failedToLoadArtist => 'Impossibile caricare l\'artista';

  @override
  String get failedToLoadAlbum => 'Impossibile caricare l\'album';

  @override
  String get albums => 'Album';

  @override
  String get singles => 'Singoli';

  @override
  String get videos => 'Video';

  @override
  String get similarArtists => 'Artisti Simili';

  @override
  String get topSongs => 'Brani più ascoltati';

  @override
  String get featuredOn => 'In Primo Piano';

  @override
  String get livePerformances => 'Esibizioni dal vivo';

  @override
  String playlistsByArtist(String artist) {
    return 'Playlist di $artist';
  }

  @override
  String get relatedReleases => 'Uscite Correlate';

  @override
  String get popular => 'Popolari';

  @override
  String get showLess => 'Mostra meno';

  @override
  String get showMore => 'Mostra altro';

  @override
  String get failedToLoadSongs => 'Impossibile caricare i brani';

  @override
  String get playTopSongs => 'Riproduci Brani Popolari';

  @override
  String get shuffle => 'Riproduzione casuale';

  @override
  String get share => 'Condividi';

  @override
  String get linkCopied => 'Link copiato';

  @override
  String get deepLinkNeedsConnection =>
      'Connettiti a Internet per aprire questo link';

  @override
  String get deepLinkOpenFailed => 'Impossibile aprire questo link';

  @override
  String get more => 'Altro';

  @override
  String playingArtist(String artistName) {
    return 'Riproduzione di $artistName…';
  }

  @override
  String get failedToPlay => 'Impossibile riprodurre';

  @override
  String shufflingArtist(String artistName) {
    return 'Riproduzione casuale di $artistName…';
  }

  @override
  String get follow => 'Segui';

  @override
  String get following => 'Seguito';

  @override
  String get artistRadio => 'Radio Artista';

  @override
  String failedToStartArtistRadio(String error) {
    return 'Impossibile avviare radio artista: $error';
  }

  @override
  String get subscribers => 'iscritti';

  @override
  String get monthlyListeners => 'Ascoltatori mensili';

  @override
  String get totalViews => 'Visualizzazioni totali';

  @override
  String get latestRelease => 'Ultima uscita';

  @override
  String get discography => 'Discografia';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String get views => 'visualizzazioni';

  @override
  String get description => 'Descrizione';

  @override
  String get failedToLoadPlaylist => 'Impossibile caricare la playlist';

  @override
  String get failedToLoadVideos => 'Impossibile caricare i video';

  @override
  String get failedToLoadSingles => 'Impossibile caricare i singoli';

  @override
  String get failedToLoadPodcast => 'Impossibile caricare il podcast';

  @override
  String get failedToLoadUser => 'Impossibile caricare il profilo utente';

  @override
  String videoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video',
      one: '1 video',
    );
    return '$_temp0';
  }

  @override
  String albumCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count album',
      one: '1 album',
    );
    return '$_temp0';
  }

  @override
  String playlistCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist',
      one: '1 playlist',
    );
    return '$_temp0';
  }

  @override
  String singleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count singoli',
      one: '1 singolo',
    );
    return '$_temp0';
  }

  @override
  String get playAll => 'Riproduci tutto';

  @override
  String get shufflePlay => 'Riproduzione casuale';

  @override
  String get addToQueue => 'Aggiungi alla Coda';

  @override
  String addedToQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0 aggiunti alla coda';
  }

  @override
  String get failedToAddToQueue => 'Impossibile aggiungere alla coda';

  @override
  String playingPlaylist(String playlistName) {
    return 'Riproduzione di $playlistName…';
  }

  @override
  String get failedToPlayPlaylist => 'Impossibile riprodurre la playlist';

  @override
  String addedEpisodesToQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodi',
      one: '1 episodio',
    );
    return '$_temp0 aggiunti alla coda';
  }

  @override
  String get noSongsInMix => 'Nessun brano in questo mix';

  @override
  String playingSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Riproduzione di $_temp0…';
  }

  @override
  String shufflingSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Riproduzione casuale di $_temp0…';
  }

  @override
  String shufflingPlaylist(String playlistName) {
    return 'Riproduzione casuale di $playlistName…';
  }

  @override
  String get allSongsAlreadyDownloading => 'Tutti i brani sono già in download';

  @override
  String get alreadyDownloaded => 'Già scaricato';

  @override
  String alreadyDownloadedSongs(int count, String playlistName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sono',
      one: 'è',
    );
    return '$_temp0 da $playlistName $_temp1 già scaricati. Scaricare di nuovo sovrascriverà i file esistenti. Continuare?';
  }

  @override
  String get back => 'Indietro';

  @override
  String get cancel => 'Annulla';

  @override
  String get confirm => 'Conferma';

  @override
  String get continueAction => 'Continua';

  @override
  String downloadingSongs(int count, String playlistName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Download di $_temp0 da $playlistName…';
  }

  @override
  String get likePlaylist => 'Mi Piace Playlist';

  @override
  String get unlikePlaylist => 'Non Mi Piace Playlist';

  @override
  String downloadedCount(int downloaded, int total) {
    return 'Scaricati $downloaded/$total';
  }

  @override
  String get downloadPlaylist => 'Scarica Playlist';

  @override
  String get downloadAlbum => 'Scarica Album';

  @override
  String get playlistEmpty => 'Questa playlist è vuota';

  @override
  String get library => 'Libreria';

  @override
  String get viewList => 'Visualizza lista';

  @override
  String get viewGrid => 'Visualizza griglia';

  @override
  String get favorites => 'Preferiti';

  @override
  String get artists => 'Artisti';

  @override
  String get playlists => 'Playlist';

  @override
  String get history => 'Cronologia';

  @override
  String get failedToLoadFavorites => 'Impossibile caricare i preferiti';

  @override
  String get failedToLoadArtists => 'Impossibile caricare gli artisti';

  @override
  String get failedToLoadPlaylists => 'Impossibile caricare le playlist';

  @override
  String get failedToLoadLikedPlaylists =>
      'Impossibile caricare le playlist con \'Mi piace\'';

  @override
  String get failedToLoadAlbums => 'Impossibile caricare gli album';

  @override
  String get failedToLoadHistory => 'Impossibile caricare la cronologia';

  @override
  String get noFavoritesYet => 'Nessun preferito ancora';

  @override
  String get noFavoritesHint =>
      'Tocca l\'icona del cuore su qualsiasi brano per aggiungerlo qui.';

  @override
  String get noFollowedArtists => 'Nessun artista seguito';

  @override
  String get noFollowedArtistsHint =>
      'Segui gli artisti dalla loro pagina per vederli qui.';

  @override
  String get myPlaylists => 'Le Mie Playlist';

  @override
  String get createPlaylist => 'Crea Playlist';

  @override
  String get noLocalPlaylistsYet => 'Nessuna playlist locale ancora.';

  @override
  String get deletePlaylist => 'Elimina playlist';

  @override
  String deletePlaylistConfirm(String name) {
    return 'Sei sicuro di voler eliminare \"$name\"?';
  }

  @override
  String get deleteDownload => 'Elimina download';

  @override
  String deleteDownloadConfirm(String name) {
    return 'Sei sicuro di voler eliminare \"$name\"?';
  }

  @override
  String get delete => 'Elimina';

  @override
  String get likedPlaylists => 'Playlist con Mi Piace';

  @override
  String get likePlaylistHint =>
      'Metti \'Mi piace\' a una playlist dalla sua pagina per vederla qui.';

  @override
  String get renamePlaylist => 'Rinomina playlist';

  @override
  String get noLikedAlbums => 'Nessun album con Mi Piace';

  @override
  String get noLikedAlbumsHint =>
      'Metti \'Mi piace\' a un album dalla sua pagina per vederlo qui.';

  @override
  String albumInfo(String artistName, String year) {
    return '$artistName · $year';
  }

  @override
  String get noListeningHistory => 'Nessuna cronologia di ascolto';

  @override
  String get noListeningHistoryHint =>
      'I brani riprodotti di recente appariranno qui.';

  @override
  String get clearHistory => 'Cancella cronologia';

  @override
  String get clearHistoryConfirm =>
      'Sei sicuro di voler cancellare tutta la cronologia di ascolto?';

  @override
  String get clear => 'Cancella';

  @override
  String get sortBy => 'Ordina per';

  @override
  String get recentlyAdded => 'Aggiunti di recente';

  @override
  String get leastRecentlyAdded => 'Meno recenti';

  @override
  String get alphabetical => 'Alfabetico (A - Z)';

  @override
  String get alphabeticalReverse => 'Alfabetico (Z - A)';

  @override
  String get failedToLoadPlaylistEntries =>
      'Impossibile caricare gli elementi della playlist';

  @override
  String get emptyPlaylist => 'Playlist vuota';

  @override
  String get emptyPlaylistHint =>
      'Aggiungi brani dal menu contestuale per far crescere la tua playlist.';

  @override
  String get remove => 'Rimuovi';

  @override
  String get playlistNameRequired => 'Il nome della playlist è obbligatorio';

  @override
  String get downloads => 'Download';

  @override
  String get failedToLoadDownloads => 'Impossibile caricare i download';

  @override
  String get noDownloadsYet => 'Nessun download ancora';

  @override
  String get noDownloadsHint =>
      'Tieni premuto su qualsiasi brano e seleziona Download\nper salvarlo per la riproduzione offline.';

  @override
  String get activeDownloads => 'Download Attivi';

  @override
  String get downloadFailed => 'Download fallito';

  @override
  String get downloadedSongs => 'Brani Scaricati';

  @override
  String get downloadCollections => 'Libreria';

  @override
  String get downloadGroupFolders => 'Cartelle';

  @override
  String get downloadSingles => 'Singoli';

  @override
  String get deleteDownloadCollection => 'Elimina collezione';

  @override
  String deleteDownloadCollectionConfirm(int count, String name) {
    return 'Eliminare tutti i $count brani scaricati in \"$name\"?';
  }

  @override
  String get selectDownloadCollection => 'Seleziona una collezione';

  @override
  String downloadGroupTrackStats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String get unknownSize => 'dimensione sconosciuta';

  @override
  String get downloadQueued => 'In coda';

  @override
  String get cancelDownload => 'Annulla download';

  @override
  String get cancelAllDownloads => 'Annulla tutto';

  @override
  String get cancelBatchDownload => 'Annulla';

  @override
  String get downloadInProgress => 'Download in corso';

  @override
  String downloadsInProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count download in corso',
      one: '1 download in corso',
    );
    return '$_temp0';
  }

  @override
  String downloadingBatchProgress(String name, int done, int total) {
    return '$name · $done/$total';
  }

  @override
  String songsDownloadedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani scaricati',
      one: '1 brano scaricato',
    );
    return '$_temp0';
  }

  @override
  String songDownloaded(String title) {
    return '$title scaricato';
  }

  @override
  String get tapToOpenDownloads => 'Tocca per aprire Download';

  @override
  String get downloadErrorWifi => 'Download consentito solo su Wi-Fi';

  @override
  String get downloadErrorNetwork =>
      'Errore di rete. Controlla la connessione.';

  @override
  String get downloadErrorStorage =>
      'Errore di archiviazione durante il download';

  @override
  String downloadsStats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String get goToSearch => 'Vai alla ricerca';

  @override
  String get sortDownloads => 'Ordina per';

  @override
  String get sortNewest => 'Più recenti';

  @override
  String get sortByTitle => 'Titolo';

  @override
  String get sortByYear => 'Anno';

  @override
  String get sortBySize => 'Più grandi';

  @override
  String downloadTimeLeft(String time) {
    return '$time rimanenti';
  }

  @override
  String get searchHint => 'Cerca brani, artisti, album...';

  @override
  String get askSearchHint => 'Descrivi la musica che vuoi…';

  @override
  String get askChip => 'Ask';

  @override
  String get askInterpretedAs => 'Interpretato come';

  @override
  String get askPlayResults => 'Riproduci risultati';

  @override
  String get askModelRequired =>
      'Scarica prima il modello Ask in Impostazioni → Ask';

  @override
  String get searchForMusic => 'Cerca musica';

  @override
  String get searchForMusicHint =>
      'Trova i tuoi brani, artisti e album preferiti';

  @override
  String get recentSearches => 'Ricerche Recenti';

  @override
  String get all => 'Tutto';

  @override
  String get songs => 'Brani';

  @override
  String get searchArtists => 'Artisti';

  @override
  String get searchAlbums => 'Album';

  @override
  String get searchPlaylists => 'Playlist';

  @override
  String get searchCommunityPlaylists => 'Playlist della community';

  @override
  String get searchFeaturedPlaylists => 'Playlist in evidenza';

  @override
  String get searchPodcasts => 'Podcast';

  @override
  String get searchEpisodes => 'Episodi';

  @override
  String get searchProfiles => 'Profili';

  @override
  String get podcasts => 'Podcast';

  @override
  String get episodes => 'Episodi';

  @override
  String get profiles => 'Profili';

  @override
  String get searchFailed => 'Ricerca fallita';

  @override
  String get noResults => 'Nessun risultato';

  @override
  String get noResultsHint => 'Prova un termine di ricerca diverso';

  @override
  String get topResult => 'Miglior Risultato';

  @override
  String get searchQuickMatches => 'Risultati rapidi';

  @override
  String get searchSuggestions => 'Suggerimenti';

  @override
  String get yourLibrary => 'La tua libreria';

  @override
  String get featuredTrack => 'Brano in evidenza';

  @override
  String get featuredArtist => 'Artista in evidenza';

  @override
  String get settingsGroupAccountApp => 'Account e app';

  @override
  String get settingsGroupListening => 'Ascolto e offline';

  @override
  String get settingsGroupData => 'Dati';

  @override
  String get androidOnly => 'Solo Android';

  @override
  String get settingsAppearanceSubtitle =>
      'Tema, AMOLED, colori e stile del vinile';

  @override
  String get settingsPlaybackSubtitle => 'Dissolvenza, Up Next, paese e lingua';

  @override
  String get settingsDownloadsSubtitle => 'Cartella, Wi-Fi e spazio disco';

  @override
  String get settingsBackgroundSubtitle =>
      'Ottimizzazione batteria per riproduzione in background';

  @override
  String get settingsPrivacySubtitle => 'Cronologia di ascolto e ricerca';

  @override
  String get settingsBackupSubtitle =>
      'Esportazione, importazione e sincronizzazione locale';

  @override
  String get settingsAboutSubtitle =>
      'Versione, licenze, aggiornamenti e donazioni';

  @override
  String get aiSettings => 'Ask';

  @override
  String get aiSettingsSubtitle =>
      'Motore per Cerca, Mix, curiosità e traduzione lyrics';

  @override
  String get aiAskModeTitle => 'Motore';

  @override
  String get aiAskModeOnDevice => 'On-device';

  @override
  String get aiAskModeCloud => 'Cloud (Gemini)';

  @override
  String get aiAskModeAuto => 'Auto';

  @override
  String get aiAskModeHint =>
      'Auto usa Gemini con chiave e rete; altrimenti il modello on-device.';

  @override
  String get aiGeminiApiKeyTitle => 'Chiave API Gemini';

  @override
  String get aiGeminiApiKeyHint =>
      'Da Google AI Studio. Solo su questo dispositivo; i prompt vanno a Google.';

  @override
  String get aiGeminiApiKeySave => 'Salva chiave';

  @override
  String get aiGeminiApiKeyClear => 'Rimuovi chiave';

  @override
  String get aiGeminiApiKeySaved => 'Chiave API salvata';

  @override
  String get aiGeminiApiKeyCleared => 'Chiave API rimossa';

  @override
  String get aiGeminiApiKeyMissing =>
      'Aggiungi una chiave Gemini per Ask Cloud';

  @override
  String get aiAskModelTitle => 'Modello on-device (Qwen3 0.6B)';

  @override
  String aiAskModelHint(int sizeMb) {
    return 'Pacchetto opzionale (~$sizeMb MB) per On-device e Auto offline.';
  }

  @override
  String get aiAskModelDownload => 'Scarica modello';

  @override
  String aiAskModelDownloading(int percent) {
    return 'Download… $percent%';
  }

  @override
  String get aiAskModelReady => 'Modello pronto';

  @override
  String get aiAskModelRemove => 'Rimuovi modello';

  @override
  String get aiAskModelFailed => 'Download del modello non riuscito';

  @override
  String get wrappedInsightAiBadge => 'Scritto con Ask';

  @override
  String get wrappedPreparingTitle => 'Prepariamo il tuo Wrapped';

  @override
  String get wrappedPreparingBody =>
      'Ask sta scrivendo la tua storia di ascolto. Può richiedere un momento.';

  @override
  String get wrappedPreparingSkip => 'Avvia comunque';

  @override
  String get statsInsightTitle => 'Insight di ascolto';

  @override
  String get system => 'Sistema';

  @override
  String get light => 'Chiaro';

  @override
  String get dark => 'Scuro';

  @override
  String get appearance => 'Aspetto';

  @override
  String get amoledDarkMode => 'Modalità scura AMOLED';

  @override
  String get amoledDarkModeHint => 'Usa lo sfondo nero puro';

  @override
  String get content => 'Contenuto';

  @override
  String get countryGl => 'Paese';

  @override
  String get languageHl => 'Lingua';

  @override
  String get playback => 'Riproduzione';

  @override
  String get crossfade => 'Dissolvenza incrociata';

  @override
  String get duration => 'Durata';

  @override
  String get restoreQueueOnStartup => 'Ripristina coda all\'avvio';

  @override
  String get autoPlayUpNext => 'Riproduzione automatica Up Next';

  @override
  String get autoPlayUpNextHint =>
      'Riproduci automaticamente contenuti correlati quando la coda termina';

  @override
  String get streamAudioQuality => 'Qualità audio streaming';

  @override
  String get mediaCacheSize => 'Dimensione cache media';

  @override
  String get mediaCacheSizeHint =>
      'Cache temporanea per il lookahead in riproduzione. I download della libreria non sono coinvolti.';

  @override
  String get downloadQuality => 'Qualità download';

  @override
  String get qualityHigh => 'Alta';

  @override
  String get qualityMid => 'Media';

  @override
  String get qualityLow => 'Bassa';

  @override
  String get downloadsSettings => 'Download';

  @override
  String get downloadFolder => 'Cartella download';

  @override
  String get defaultLocation => 'Posizione predefinita';

  @override
  String get downloadOnlyOnWifi => 'Scarica solo su Wi-Fi';

  @override
  String get backgroundPlayback => 'Riproduzione in Background';

  @override
  String get privacy => 'Privacy';

  @override
  String get account => 'Account';

  @override
  String get settingsAccountSubtitle =>
      'Accedi con YouTube per feed personalizzati';

  @override
  String get accountSignedIn => 'Accesso effettuato';

  @override
  String get accountGuest => 'Non autenticato';

  @override
  String get accountSignIn => 'Accedi con YouTube';

  @override
  String get accountSignInHint =>
      'Sblocca la libreria e i brani con limite di età';

  @override
  String get accountSignOut => 'Esci';

  @override
  String get accountSignOutConfirm =>
      'Rimuovere l’accesso YouTube salvato su questo dispositivo?';

  @override
  String get accountLinkDevice => 'Collega un dispositivo';

  @override
  String get accountLinkDeviceHint =>
      'Inquadra il QR su TV o Linux per inviare l’accesso';

  @override
  String get accountSignInUnavailable =>
      'L’accesso non è disponibile su questo dispositivo';

  @override
  String get accountSignInFailed =>
      'Impossibile completare l’accesso. Riprova.';

  @override
  String get accountLoginDesktopStarting =>
      'Apertura della finestra di accesso YouTube…';

  @override
  String get accountLoginDesktopHint =>
      'Completa l’accesso nella finestra di YouTube appena aperta. Si chiude da sola quando la sessione è pronta.';

  @override
  String get accountLoginDesktopFinishing =>
      'Accesso effettuato, sincronizzazione della libreria…';

  @override
  String get accountLoginDesktopFailed =>
      'Accesso con Google non riuscito. Riprova o collega il dispositivo dal telefono.';

  @override
  String get accountLoginUseQr => 'Collega con il telefono';

  @override
  String get accountLoginMethodWebview => 'Accedi con Google';

  @override
  String get accountLoginMethodWebviewHint =>
      'Apri una finestra di accesso YouTube su questo computer';

  @override
  String get accountLoginMethodQrHint =>
      'Inquadra un codice QR da un telefono Android già connesso sulla stessa Wi-Fi';

  @override
  String get deviceLinkTitle => 'Collega dispositivi';

  @override
  String get deviceLinkIntro =>
      'Inquadra il QR mostrato in Sonora su TV o computer. Questo telefono deve già essere autenticato.';

  @override
  String get deviceLinkOpenCamera => 'Apri fotocamera';

  @override
  String get deviceLinkScanHint => 'Punta la fotocamera sul QR del dispositivo';

  @override
  String get deviceLinkSasHint =>
      'Questo codice deve coincidere con l’altro dispositivo. Se non coincide, tocca Annulla.';

  @override
  String get deviceLinkSend => 'Invia accesso';

  @override
  String get deviceLinkSending => 'Invio in corso…';

  @override
  String get deviceLinkDone => 'Inviato — completa sull’altro dispositivo';

  @override
  String get deviceLinkNeedLogin =>
      'Accedi prima su questo telefono, poi inquadra il QR.';

  @override
  String get deviceLinkQrTitle => 'Inquadra con l’app Sonora';

  @override
  String get deviceLinkQrHint =>
      'Sul telefono apri Sonora → Impostazioni → Account → Collega un dispositivo e inquadra questo codice. Entrambi i dispositivi devono essere sulla stessa Wi-Fi.';

  @override
  String get deviceLinkQrWaiting => 'In attesa del telefono…';

  @override
  String get deviceLinkQrSasHint =>
      'Il telefono mostrerà lo stesso codice. Invia solo se coincidono.';

  @override
  String get deviceLinkErrorNetwork =>
      'Impossibile raggiungere questo dispositivo. Controlla la Wi-Fi e riprova.';

  @override
  String get deviceLinkErrorTimeout =>
      'Tempo scaduto. Genera un nuovo QR e riprova.';

  @override
  String get deviceLinkErrorPayload =>
      'QR non valido. Generane uno nuovo e riprova.';

  @override
  String get deviceLinkErrorGeneric => 'Qualcosa è andato storto. Riprova.';

  @override
  String get deviceLinkNoLanIp =>
      'Nessun indirizzo Wi-Fi trovato. Connettiti a una rete e riprova.';

  @override
  String get deviceLinkRegenerate => 'Nuovo QR';

  @override
  String get trackListeningHistory => 'Traccia cronologia di ascolto';

  @override
  String get clearSearchHistory => 'Cancella cronologia ricerca';

  @override
  String get clearListeningHistory => 'Cancella cronologia di ascolto';

  @override
  String get clearSearchHistoryConfirm =>
      'Questa azione non può essere annullata.';

  @override
  String get searchHistoryCleared => 'Cronologia ricerca cancellata';

  @override
  String get listeningHistoryCleared => 'Cronologia di ascolto cancellata';

  @override
  String get backupRestore => 'Backup e Ripristino';

  @override
  String get exportData => 'Esporta dati';

  @override
  String get exportDataHint => 'Salva playlist, Mi Piace e impostazioni';

  @override
  String get importData => 'Importa dati';

  @override
  String get importDataHint => 'Ripristina da un file di backup';

  @override
  String backupSaved(String path) {
    return 'Backup salvato in $path';
  }

  @override
  String get backupExportedSuccessfully => 'Backup esportato con successo';

  @override
  String get exportFailed => 'Esportazione fallita';

  @override
  String get importBackup => 'Importa backup';

  @override
  String get importBackupConfirm =>
      'Questo aggiungerà brani, artisti e playlist di backup alla tua libreria esistente. Nessun dato verrà sovrascritto.';

  @override
  String get import => 'Importa';

  @override
  String get backupImportedSuccessfully => 'Backup importato con successo';

  @override
  String get importFailed => 'Importazione fallita';

  @override
  String get networkPermissionDenied =>
      'Permesso di rete negato. Controlla i permessi dell\'app.';

  @override
  String get localSync => 'Sincronizzazione Locale (Wi-Fi)';

  @override
  String get localSyncEnabled => 'Visibilità locale';

  @override
  String get localSyncEnabledHint =>
      'Consenti ad altri dispositivi Sonora sulla stessa rete Wi-Fi di sincronizzare i dati della libreria. Le impostazioni rimangono locali.';

  @override
  String get syncNow => 'Sincronizza Libreria';

  @override
  String get syncNowHint =>
      'Trova altri dispositivi Sonora sulla rete Wi-Fi e unisci i dati della libreria (Mi Piace, playlist, cronologia). Le impostazioni non vengono sincronizzate.';

  @override
  String get searchingDevices => 'Ricerca dispositivi…';

  @override
  String get noDevicesFound =>
      'Nessun dispositivo Sonora trovato sulla rete locale';

  @override
  String get pairingRequiredTitle => 'Associazione Richiesta';

  @override
  String get pairingRequiredDesc =>
      'Inserisci il PIN da 4 cifre visualizzato sull\'altro dispositivo per autorizzare l\'associazione.';

  @override
  String get incorrectPinError => 'PIN di associazione errato. Riprova.';

  @override
  String get devicePairingTitle => 'Associazione Dispositivo';

  @override
  String devicePairingDesc(String name) {
    return 'Il dispositivo \"$name\" vuole associarsi. Digita questo PIN sull\'altro dispositivo per autorizzarlo:';
  }

  @override
  String get resetPairedDevices => 'Resetta dispositivi associati';

  @override
  String get resetPairedDevicesSuccess => 'Associazioni resettate con successo';

  @override
  String get resetPairedDevicesDesc =>
      'Rimuovi l\'associazione con tutti i dispositivi';

  @override
  String get pairingRemovedError =>
      'L\'altro dispositivo ha rimosso l\'associazione. Effettua nuovamente l\'accoppiamento.';

  @override
  String get paired => 'Associato';

  @override
  String get pairedDevicesSection => 'I miei dispositivi';

  @override
  String get otherDevicesSection => 'Dispositivi rilevati';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Scollegato';

  @override
  String get resetPairedDevicesConfirmTitle => 'Resetta Dispositivi Associati';

  @override
  String get resetPairedDevicesConfirmMsg =>
      'Sei sicuro di voler rimuovere l\'associazione con tutti i dispositivi? Le sincronizzazioni future richiederanno un nuovo accoppiamento.';

  @override
  String get pairingSuccess => 'Dispositivo associato con successo!';

  @override
  String get accept => 'Consenti';

  @override
  String get reject => 'Rifiuta';

  @override
  String get syncStageExporting => 'Esportazione della libreria locale...';

  @override
  String get syncStageExchanging => 'Scambio dati con il dispositivo...';

  @override
  String get syncStageMerging => 'Unione della libreria...';

  @override
  String get syncStageFinalizing => 'Completamento...';

  @override
  String get syncSummaryTitle => 'Riepilogo Sincronizzazione';

  @override
  String get syncSummarySuccess => 'Libreria sincronizzata con successo!';

  @override
  String syncSummaryAddedSongs(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani preferiti aggiunti',
      one: '1 brano preferito aggiunto',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedPlaylists(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist aggiunte',
      one: '1 playlist aggiunta',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedAlbums(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count album aggiunti',
      one: '1 album aggiunto',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedArtists(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artisti aggiunti',
      one: '1 artista aggiunto',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedHistory(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ascolti aggiunti',
      one: '1 ascolto aggiunto',
    );
    return '$_temp0';
  }

  @override
  String get syncSummaryNoChanges => 'La tua libreria è già aggiornata!';

  @override
  String get localSyncAutoEnabled => 'Sincronizzazione Automatica';

  @override
  String get localSyncAutoEnabledHint =>
      'La sincronizzazione avviene all\'avvio dell\'applicazione, alla connessione a reti Wi-Fi e periodicamente ogni 30 minuti.';

  @override
  String get playlistConflictStrategy => 'Gestione Conflitti Playlist';

  @override
  String get playlistConflictStrategyHint =>
      'Scegli come gestire i conflitti di nomi duplicati per le playlist';

  @override
  String get conflictStrategyMerge => 'Unisci i brani';

  @override
  String get conflictStrategyKeepBoth => 'Mantieni entrambe (Rinomina)';

  @override
  String get conflictStrategyOverwrite => 'Sovrascrivi playlist locale';

  @override
  String get notificationSyncTitle => 'Sincronizzazione Sonora Completata';

  @override
  String notificationSyncBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuovi elementi',
      one: '1 nuovo elemento',
    );
    return 'Aggiunto $_temp0 alla tua libreria';
  }

  @override
  String get syncSuccess => 'Libreria sincronizzata con successo!';

  @override
  String syncFailed(String error) {
    return 'Sincronizzazione fallita: $error';
  }

  @override
  String get syncingData => 'Sincronizzazione in corso...';

  @override
  String get devicesFound => 'Dispositivi trovati:';

  @override
  String get syncRejected =>
      'La richiesta di sincronizzazione è stata rifiutata dal dispositivo remoto.';

  @override
  String get connectionError =>
      'Impossibile connettersi al dispositivo remoto. Verifica che entrambi i dispositivi siano sulla stessa rete Wi-Fi.';

  @override
  String get updates => 'Aggiornamenti';

  @override
  String get checkOnStartup => 'Controlla all\'avvio';

  @override
  String get checkOnStartupHint =>
      'Controllo automatico aggiornamenti (max una volta ogni 24h)';

  @override
  String get checkNow => 'Controlla ora';

  @override
  String get updateAvailable => 'Aggiornamento Disponibile';

  @override
  String get upToDate => 'Aggiornato';

  @override
  String currentVersion(String version) {
    return 'Versione attuale: $version';
  }

  @override
  String latestVersion(String version) {
    return 'Ultima versione: $version';
  }

  @override
  String get close => 'Chiudi';

  @override
  String get downloadUpdate => 'Scarica Aggiornamento';

  @override
  String updateCheckFailed(String error) {
    return 'Controllo aggiornamento fallito: $error';
  }

  @override
  String get checkingForUpdates => 'Verifica aggiornamenti…';

  @override
  String get downloadingUpdate => 'Scaricamento aggiornamento…';

  @override
  String get verifyingUpdate => 'Verifica dell\'aggiornamento…';

  @override
  String get installingUpdate => 'Installazione aggiornamento…';

  @override
  String get installingUpdateAuthHint =>
      'Inserisci la password di amministratore quando richiesto.';

  @override
  String get restartingApp => 'Riavvio di Sonora…';

  @override
  String get downloadComplete => 'Download completato';

  @override
  String get installUpdate => 'Installa';

  @override
  String get updateChecksumFailed =>
      'Impossibile verificare il file scaricato. Riprova.';

  @override
  String get updateNoAuthAgent =>
      'Nessun gestore di autenticazione di sistema disponibile. Scarica l\'aggiornamento manualmente da GitHub.';

  @override
  String get updateInstallFailed =>
      'Impossibile installare il pacchetto di aggiornamento. Puoi riprovare o scaricarlo manualmente da GitHub.';

  @override
  String get openGitHubReleases => 'Apri GitHub Releases';

  @override
  String get error => 'Errore';

  @override
  String get unknownError => 'Errore sconosciuto';

  @override
  String get support => 'Supporto';

  @override
  String get donate => 'Dona';

  @override
  String get donateHint => 'Supporta lo sviluppo con una donazione';

  @override
  String get supportSonoraTitle => 'Supporta Sonora';

  @override
  String get supportSonoraBody =>
      'Sonora è gratuita e open-source. Una piccola donazione aiuta a coprire i costi di sviluppo e del proxy Ask.';

  @override
  String get supportSonoraCompactHint =>
      'Offri un caffè per sostenere sviluppo e Ask';

  @override
  String get aiCommunitySupportNote =>
      'Il proxy gratuito è sostenuto dalla community.';

  @override
  String get aiCommunitySupportAction => 'Offri un caffè';

  @override
  String get settingsBackgroundOptimizedBadge => 'Senza restrizioni';

  @override
  String get settingsBackgroundRestrictedBadge => 'Verifica batteria';

  @override
  String get settingsAiPulseActiveHint => 'Notifiche Pulse attive';

  @override
  String get settingsAccountTapToSignIn =>
      'Accedi per sincronizzare playlist, gusti e libreria';

  @override
  String get settingsAccountManageHint => 'Gestisci la sessione YouTube Music';

  @override
  String get about => 'Info';

  @override
  String get appVersion => 'Versione app';

  @override
  String get licenses => 'Licenze';

  @override
  String get gitHubRepository => 'Repository GitHub';

  @override
  String get batteryOptimization => 'Ottimizzazione Batteria';

  @override
  String get batteryOptimizationHint =>
      'Consenti all\'app di funzionare senza interruzioni in background';

  @override
  String get disableBatteryOptimization => 'Disabilita ottimizzazione batteria';

  @override
  String get disableBatteryOptimizationHint =>
      'Impedisce ad Android di fermare la riproduzione quando l\'app è in background';

  @override
  String get manufacturerBatteryOptimization =>
      'Ottimizzazione batteria produttore';

  @override
  String get manufacturerBatteryOptimizationHint =>
      'Funzioni aggiuntive di risparmio energetico del produttore del dispositivo';

  @override
  String get backgroundPlaybackPromptTitle => 'Riproduzione in background';

  @override
  String get backgroundPlaybackPromptMessage =>
      'Android potrebbe interrompere la musica quando Sonora è in background. Disabilita l\'ottimizzazione batteria per mantenere la riproduzione fluida.';

  @override
  String get disableNow => 'Disabilita ora';

  @override
  String get notNow => 'Non ora';

  @override
  String get dontShowAgain => 'Non mostrare più';

  @override
  String get batteryPromptDismissedHint =>
      'Puoi comunque disabilitare l\'ottimizzazione batteria in Impostazioni → Riproduzione in background se la musica in background viene interrotta.';

  @override
  String get playingFrom => 'RIPRODOTTO DA';

  @override
  String get nowPlaying => 'IN RIPRODUZIONE';

  @override
  String get openPlayer => 'Apri lettore';

  @override
  String get fromTheAlbum => 'Dall\'album';

  @override
  String get aboutTheArtist => 'Informazioni sull\'artista';

  @override
  String get fromThePodcast => 'Dal podcast';

  @override
  String catalogSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '$count brano',
    );
    return '$_temp0';
  }

  @override
  String get previousTrack => 'Precedente';

  @override
  String get nextTrack => 'Successivo';

  @override
  String previousTrackNamed(String title) {
    return 'Precedente, $title';
  }

  @override
  String nextTrackNamed(String title) {
    return 'Successivo, $title';
  }

  @override
  String get mv => 'MV';

  @override
  String get unknownArtist => 'Artista Sconosciuto';

  @override
  String get lyrics => 'Testi';

  @override
  String get playerAskCuriosities => 'Curiosità';

  @override
  String get playerAskOriginal => 'Originale';

  @override
  String get playerAskTranslate => 'Traduci';

  @override
  String get playerAskTranslateLyrics => 'Traduci testo';

  @override
  String get playerAskAiDisclaimerTitle => 'Elaborazione AI';

  @override
  String get playerAskAiDisclaimerBody =>
      'Generato da Ask da fonti web o dal testo già caricato — non è contenuto ufficiale di YouTube Music o Wikipedia. Verifica i fatti importanti.';

  @override
  String get playerAskSources => 'Fonti';

  @override
  String get playerAskClose => 'Chiudi';

  @override
  String get playerAskCloudRequired =>
      'Serve Ask Cloud con una chiave API Gemini';

  @override
  String get playerAskNoSources =>
      'Non sono state trovate fonti affidabili per questo brano';

  @override
  String get playerAskNoLyrics => 'Nessun testo disponibile da tradurre';

  @override
  String get playerAskEmpty => 'Ask ha restituito un risultato vuoto';

  @override
  String get playerAskFailed => 'Ask non è riuscito. Riprova';

  @override
  String get related => 'Correlati';

  @override
  String get failedToLoadRelated => 'Impossibile caricare i correlati';

  @override
  String get noRelatedContent => 'Nessun contenuto correlato disponibile';

  @override
  String get showAll => 'Vedi tutto';

  @override
  String get queue => 'Coda';

  @override
  String get sleepTimerActive => 'Timer sleep attivo';

  @override
  String get sleepTimer => 'Timer sleep';

  @override
  String hours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ore',
      one: '$count ora',
    );
    return '$_temp0';
  }

  @override
  String minutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minuti',
      one: '$count minuto',
    );
    return '$_temp0';
  }

  @override
  String get cancelTimer => 'Annulla Timer';

  @override
  String get devices => 'Dispositivi';

  @override
  String get shuffleOn => 'Casuale attivo';

  @override
  String get shuffleOff => 'Casuale disattivato';

  @override
  String get repeatAll => 'Ripeti tutto';

  @override
  String get repeatOne => 'Ripeti uno';

  @override
  String get repeatOff => 'Ripetizione disattivata';

  @override
  String get queueIsEmpty => 'La coda è vuota';

  @override
  String get lyricsNotAvailable => 'Testi non disponibili';

  @override
  String get upNext => 'In arrivo';

  @override
  String get noUpcomingSongs => 'Nessun brano in arrivo';

  @override
  String get playingNext => 'In coda';

  @override
  String get userQueueEmpty =>
      'Nessun brano in coda. Aggiungi brani dal menu o usa Riproduci tutto.';

  @override
  String get upNextWillPopulate =>
      'Up Next si popolerà automaticamente quando la coda finirà.';

  @override
  String get autoplayDisabled =>
      'Autoplay disattivato. Attivalo per avere brani simili quando la coda finisce.';

  @override
  String get autoplayEnable => 'Attiva';

  @override
  String get autoplayDisable => 'Disattiva autoplay';

  @override
  String get queueNowPlayingChip => 'In riproduzione';

  @override
  String get clearQueue => 'Svuota';

  @override
  String get clearQueueConfirmTitle => 'Svuotare la coda?';

  @override
  String get clearQueueConfirmMessage =>
      'I brani in coda verranno rimossi. Il brano corrente e Up Next restano.';

  @override
  String get playNow => 'Riproduci Ora';

  @override
  String get playNext => 'Riproduci Dopo';

  @override
  String get quickActionPlay => 'Riproduci';

  @override
  String get quickActionNext => 'Dopo';

  @override
  String get quickActionQueue => 'In coda';

  @override
  String get quickActionRadio => 'Radio';

  @override
  String get quickActionPlaylist => 'Playlist';

  @override
  String get quickActionTimer => 'Timer';

  @override
  String get playerTabNotes => 'Note';

  @override
  String get playerTabRelated => 'Simili';

  @override
  String get playerTabAsk => 'Ask';

  @override
  String get goToArtist => 'Vai all\'Artista';

  @override
  String get goToArtists => 'Vai agli artisti';

  @override
  String get goToAlbum => 'Vai all\'Album';

  @override
  String get goToPlaylist => 'Vai alla Playlist';

  @override
  String get startRadio => 'Avvia Radio';

  @override
  String get failedToStartRadio => 'Impossibile avviare radio';

  @override
  String get queueTuneLabel => 'Sintonizza coda';

  @override
  String get failedToTuneQueue => 'Impossibile aggiornare la coda';

  @override
  String get addToPlaylist => 'Aggiungi a Playlist';

  @override
  String get downloaded => 'Scaricato';

  @override
  String get download => 'Scarica';

  @override
  String get alreadyDownloadedConfirm =>
      'Questo brano è già scaricato. Scaricare di nuovo sovrascriverà il file esistente. Continuare?';

  @override
  String get downloadStarted => 'Download avviato';

  @override
  String get like => 'Mi Piace';

  @override
  String get liked => 'Preferito';

  @override
  String get unlike => 'Non Mi Piace';

  @override
  String get createNewPlaylist => 'Crea Nuova Playlist';

  @override
  String addedTo(String name) {
    return 'Aggiunto a \"$name\"';
  }

  @override
  String addedToPlaylist(String playlistName) {
    return 'Aggiunto a \"$playlistName\"';
  }

  @override
  String get continueListening => 'Continua ad ascoltare';

  @override
  String get yourMusicZone => 'La tua musica';

  @override
  String get discoverZone => 'Scopri';

  @override
  String get forYouZone => 'Per te';

  @override
  String get pickedForYou => 'Scelti per te';

  @override
  String get refresh => 'Aggiorna';

  @override
  String get failedToLoadHomeFeed => 'Impossibile caricare la home';

  @override
  String get yourPlaylists => 'Le tue playlist';

  @override
  String get yourArtists => 'I tuoi artisti';

  @override
  String get likedAlbumsHome => 'Album preferiti';

  @override
  String get newReleases => 'Nuove uscite';

  @override
  String get trending => 'Di tendenza';

  @override
  String get discover => 'Scopri';

  @override
  String get similarArtistsHome => 'Artisti simili';

  @override
  String get explore => 'Esplora';

  @override
  String get charts => 'Classifiche';

  @override
  String get moodsAndGenres => 'Mood e generi';

  @override
  String get topArtists => 'Artisti più ascoltati';

  @override
  String get chartVideos => 'Video musicali top';

  @override
  String get chartDaily => 'Giornaliere';

  @override
  String get chartWeekly => 'Settimanali';

  @override
  String get chartGenres => 'Generi';

  @override
  String get chartLanguages => 'Lingue';

  @override
  String get failedToLoadExplore => 'Impossibile caricare Esplora';

  @override
  String get noContentAvailable => 'Nessun contenuto disponibile';

  @override
  String get retry => 'Riprova';

  @override
  String get newPlaylist => 'Nuova playlist';

  @override
  String get playlistName => 'Nome playlist';

  @override
  String get myPlaylist => 'La mia playlist';

  @override
  String get save => 'Salva';

  @override
  String get onLabel => 'On';

  @override
  String get offLabel => 'Off';

  @override
  String get reduceEffects => 'Riduci effetti visivi';

  @override
  String get reduceEffectsHint =>
      'Disattiva sfocature e ombreggiature complesse per risparmiare batteria e migliorare le prestazioni su dispositivi datati';

  @override
  String get goodMorning => 'Buongiorno';

  @override
  String get goodAfternoon => 'Buon pomeriggio';

  @override
  String get goodEvening => 'Buonasera';

  @override
  String get castToDevice => 'Invia a un dispositivo';

  @override
  String get castNoDevices => 'Nessun dispositivo';

  @override
  String get castNoDevicesHint =>
      'Assicurati che TV o speaker siano accesi e sulla stessa rete Wi‑Fi, poi riprova.';

  @override
  String get castScanAgain => 'Scansiona di nuovo';

  @override
  String castConnectedTo(String name) {
    return 'Connesso a $name';
  }

  @override
  String get disconnect => 'Disconnetti';

  @override
  String get alexaBluetooth => 'Amazon Alexa (Bluetooth)';

  @override
  String get alexaBluetoothInstructions =>
      'Dì \"Alexa, connetti Bluetooth\" ed esegui l\'accoppiamento dal pannello del tuo dispositivo.';

  @override
  String get openBluetoothSettings => 'Apri impostazioni Bluetooth';

  @override
  String get offlineNotification => 'Sei offline';

  @override
  String get connectionRestored => 'Connessione ripristinata';

  @override
  String get weakConnectionError =>
      'La connessione internet è debole o assente. Controlla la rete o riproduci i brani scaricati.';

  @override
  String get youtubeRateLimitedError =>
      'YouTube ha limitato temporaneamente questa rete. Aspetta un po\', prova i dati mobili o riproduci i brani scaricati.';

  @override
  String trackUnplayable(String title) {
    return 'Impossibile riprodurre \"$title\".';
  }

  @override
  String trackUnplayableSkipped(String title) {
    return 'Impossibile riprodurre \"$title\". Passo al successivo.';
  }

  @override
  String tracksUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non disponibili',
      one: '1 non disponibile',
    );
    return '$_temp0';
  }

  @override
  String get connection => 'Connessione';

  @override
  String get offlineMode => 'Modalità offline';

  @override
  String get offlineModeHint =>
      'Riproduci solo i brani scaricati e disabilita le azioni di rete';

  @override
  String get offlineModeActiveMessage =>
      'Modalità offline attiva. Puoi riprodurre solo i brani scaricati.';

  @override
  String get offlineModeKeepCurrentHint =>
      'Modalità offline attiva. Questo brano finirà; il successivo parte solo se scaricato.';

  @override
  String get noConnectionActiveMessage =>
      'Nessuna connessione internet. Lo streaming potrebbe fallire — i brani scaricati funzionano ancora.';

  @override
  String get goToDownloads => 'Vai a Downloads';

  @override
  String get disableOfflineMode => 'Disattiva offline';

  @override
  String get offlineModeDisabled => 'Modalità offline disattivata';

  @override
  String get noConnectionMessage => 'Connessione assente. Controlla la rete.';

  @override
  String get importPlaylist => 'Importa Playlist';

  @override
  String get importPlaylistHint =>
      'Incolla un link a una playlist YouTube Music o Spotify.';

  @override
  String get youtubePlaylistUrl => 'URL playlist YouTube o Spotify';

  @override
  String get playlistUrlRequired => 'Un URL o ID playlist è richiesto';

  @override
  String get playlistImported => 'Playlist importata con successo';

  @override
  String playlistImportedPartial(int imported, int total) {
    return 'Importati $imported di $total brani';
  }

  @override
  String get importing => 'Importazione in corso...';

  @override
  String importingProgress(int current, int total) {
    return 'Importazione $current/$total…';
  }

  @override
  String get importMatchReviewTitle => 'Scegli il brano giusto';

  @override
  String importMatchReviewProgress(int current, int total) {
    return 'Brano $current/$total';
  }

  @override
  String get importMatchReviewSpotifyLabel => 'Da Spotify';

  @override
  String get importMatchSkip => 'Salta';

  @override
  String get importMatchSkipAll => 'Salta tutti i rimanenti';

  @override
  String get importMatchReviewing => 'Revisione match…';

  @override
  String get importProgressMatching => 'Corrispondenza su YouTube Music';

  @override
  String get importProgressSaving => 'Salvataggio playlist…';

  @override
  String get importAiAssistReadyTitle => 'Assistenza Ask disponibile';

  @override
  String get importAiAssistReadyBody =>
      'Se un match è incerto, Ask può riscrivere la ricerca — confermi tu prima del salvataggio.';

  @override
  String get importAiAssistDisabledTitle => 'Assistenza Ask disattivata';

  @override
  String get importAiAssistDisabledBody =>
      'Scarica il modello Ask in Impostazioni → Ask per migliorare i match Spotify incerti.';

  @override
  String get importAiAssistOpenSettings => 'Apri impostazioni Ask';

  @override
  String get importJobMinimize => 'Esegui in background';

  @override
  String get importJobTapToExpand => 'Tocca per espandere';

  @override
  String get importJobTapToReview => 'Tocca per scegliere i match';

  @override
  String get importJobAlreadyRunning => 'Un\'importazione è già in corso';

  @override
  String get invalidPlaylistUrlOrId =>
      'URL playlist YouTube o Spotify non valido';

  @override
  String get playlistEmptyError =>
      'La playlist è vuota o non è stato possibile recuperarla';

  @override
  String get playlistNoMatchesError =>
      'Nessun brano di questa playlist Spotify è stato trovato su YouTube Music';

  @override
  String get playlistSyncError =>
      'Errore durante la sincronizzazione. Controlla la connessione internet.';

  @override
  String get linkedBadge => 'Collegata';

  @override
  String get linkedToSpotify => 'Collegata a Spotify';

  @override
  String get linkedToYouTube => 'Collegata a YouTube';

  @override
  String get syncFromSpotify => 'Sincronizza da Spotify';

  @override
  String get syncFromYouTube => 'Sincronizza da YouTube';

  @override
  String get syncFromRemote => 'Sincronizza da remoto';

  @override
  String get syncingPlaylist => 'Sincronizzazione…';

  @override
  String get unlinkPlaylist => 'Scollega';

  @override
  String unlinkPlaylistConfirm(String name) {
    return 'Scollegare \"$name\"? Resterà una playlist locale e non si sincronizzerà più.';
  }

  @override
  String playlistSyncConfirm(String name, String source) {
    return 'Sincronizzare \"$name\" da $source? Le modifiche locali a brani e ordine verranno sostituite dalla playlist remota. Il nome personalizzato resta.';
  }

  @override
  String get playlistUnlinked => 'Playlist scollegata';

  @override
  String playlistAlreadyImported(String name) {
    return 'Già importata come \"$name\". Sincronizzare e sostituire la tracklist locale con quella remota?';
  }

  @override
  String get syncInstead => 'Sincronizza';

  @override
  String get playlistSyncNoChanges => 'Già aggiornata';

  @override
  String get playlistSyncSpotifyLagHint =>
      'Spotify non pubblica subito le modifiche sui link pubblici — possono servire ore';

  @override
  String get playlistSyncSpotifyUnstable =>
      'Spotify sta ancora aggiornando questa playlist. Riprova più tardi — i brani locali non sono stati modificati.';

  @override
  String get playlistSyncSpotifyCooldown =>
      'Il sync da Spotify è limitato a una volta ogni 12 ore (i link pubblici si aggiornano lentamente)';

  @override
  String get playlistSyncSpotifyRateLimitHint =>
      'I link pubblici di Spotify si aggiornano lentamente. Puoi sincronizzare al massimo una volta ogni 12 ore.';

  @override
  String playlistSyncResult(
    int added,
    int removed,
    String reorderPart,
    String skipPart,
  ) {
    return '$added aggiunti · $removed rimossi$reorderPart$skipPart';
  }

  @override
  String get playlistSyncReorderPart => ' · ordine aggiornato';

  @override
  String playlistSyncSkipPart(int count) {
    return ' · $count saltati';
  }

  @override
  String get mixes => 'Mix';

  @override
  String get mostPlayed => 'I più ascoltati';

  @override
  String get mostPlayedDesc => 'I brani che hai ascoltato più spesso';

  @override
  String get recentlyPlayed => 'Ascoltati di recente';

  @override
  String get recentlyPlayedDesc => 'I brani che hai ascoltato di recente';

  @override
  String get forgottenFavorites => 'Preferiti dimenticati';

  @override
  String get forgottenFavoritesDesc =>
      'I brani preferiti che non ascolti da un po\'';

  @override
  String get yourMixes => 'I tuoi Mix';

  @override
  String get mixForThisMoment => 'Mix per questo momento';

  @override
  String get mixForThisMomentHint =>
      'Descrivi un mood — Sonora crea una coda dalla tua libreria e dal catalogo';

  @override
  String get savePlaylist => 'Salva playlist';

  @override
  String momentMixSaved(String playlistName) {
    return 'Salvata come \"$playlistName\"';
  }

  @override
  String get mixMoodCalm => 'Calmo';

  @override
  String get mixMoodEnergetic => 'Energico';

  @override
  String get mixMoodFocus => 'Concentrazione';

  @override
  String get mixMoodHappy => 'Felice';

  @override
  String get mixMoodMelancholic => 'Malinconico';

  @override
  String get mixMoodRomantic => 'Romantico';

  @override
  String get mixMoodWorkout => 'Allenamento';

  @override
  String get mixMoodParty => 'Festa';

  @override
  String get mixMoodChill => 'Chill';

  @override
  String get mixEnergyLow => 'Energia bassa';

  @override
  String get mixEnergyMedium => 'Energia media';

  @override
  String get mixEnergyHigh => 'Energia alta';

  @override
  String get artworkStyle => 'Copertina nel player';

  @override
  String get artworkStyleHint =>
      'Vinile con braccio, disco pulse, barre animate, oppure la copertina';

  @override
  String get artworkStyleVinyl => 'Vinile';

  @override
  String get artworkStylePulse => 'Pulse';

  @override
  String get artworkStyleBars => 'Barre';

  @override
  String get artworkStylePlain => 'Disattivo';

  @override
  String get brandAccent => 'Colore principale';

  @override
  String get brandAccentHint =>
      'Ricolora playback, selezioni e riempimenti di marca. Le superfici restano quelle di Pulse.';

  @override
  String get brandAccentCyan => 'Ciano';

  @override
  String get brandAccentAzure => 'Azzurro';

  @override
  String get brandAccentIndigo => 'Indaco';

  @override
  String get brandAccentViolet => 'Viola';

  @override
  String get brandAccentFuchsia => 'Fucsia';

  @override
  String get brandAccentRose => 'Rosa';

  @override
  String get brandAccentRed => 'Rosso';

  @override
  String get brandAccentOrange => 'Arancio';

  @override
  String get brandAccentAmber => 'Ambra';

  @override
  String get brandAccentLime => 'Lime';

  @override
  String get brandAccentGreen => 'Verde';

  @override
  String get brandAccentMint => 'Menta';

  @override
  String get equalizer => 'Equalizzatore';

  @override
  String get equalizerEnabled => 'Equalizzatore attivo';

  @override
  String get linuxEqualizerUnavailable => 'Usa l\'equalizzatore di sistema';

  @override
  String get linuxEqualizerHint =>
      'Su Linux Sonora non applica un EQ interno. Usa EasyEffects o l\'equalizzatore PipeWire / PulseAudio.';

  @override
  String get presetCustom => 'Personalizzato';

  @override
  String get presetFlat => 'Flat';

  @override
  String get presetBassBoost => 'Amplificazione Bassi';

  @override
  String get presetRock => 'Rock';

  @override
  String get presetPop => 'Pop';

  @override
  String get presetClassical => 'Classica';

  @override
  String get presetVocal => 'Vocale';

  @override
  String get stats => 'Statistiche';

  @override
  String get listeningTime => 'Tempo di ascolto';

  @override
  String get insufficientData =>
      'Ascolta più brani per sbloccare le statistiche!';

  @override
  String get wrappedTitle => 'Sonora Wrapped';

  @override
  String get minutesLabel => 'minuti';

  @override
  String get startWrapped => 'Scopri il tuo Wrapped';

  @override
  String get wrappedIntro => 'Il tuo ascolto su Sonora';

  @override
  String get wrappedReplay => 'Rivedi il tuo Wrapped';

  @override
  String get wrappedTimeSubtitle =>
      'Hai trascorso parecchio tempo in compagnia della musica!';

  @override
  String get wrappedTopArtistSubtitle =>
      'Il tuo artista preferito in assoluto!';

  @override
  String get wrappedTopSongsSubtitle => 'La colonna sonora dei tuoi giorni';

  @override
  String get wrappedSummary => 'Il tuo profilo musicale';

  @override
  String wrappedTitleForYear(int year) {
    return 'Sonora Wrapped $year';
  }

  @override
  String wrappedIntroForYear(int year) {
    return 'Il tuo $year su Sonora';
  }

  @override
  String wrappedReplayForYear(int year) {
    return 'Rivedi il tuo Wrapped $year';
  }

  @override
  String get wrappedRestart => 'Ricomincia';

  @override
  String get wrappedShare => 'Condividi';

  @override
  String wrappedShareHeader(int year) {
    return 'Il mio Sonora Wrapped $year!';
  }

  @override
  String get wrappedShareHeaderGeneric => 'Il mio profilo musicale su Sonora!';

  @override
  String wrappedShareListeningTime(int minutes) {
    return 'Tempo di ascolto: $minutes minuti';
  }

  @override
  String wrappedShareTopArtist(String artist) {
    return 'Top Artista: $artist';
  }

  @override
  String wrappedShareTopSong(String song) {
    return 'Top Brano: $song';
  }

  @override
  String wrappedShareTopPodcast(String podcast) {
    return 'Top Podcast: $podcast';
  }

  @override
  String get wrappedShareFooter => 'Ascoltato su Sonora Player 🎧';

  @override
  String get plays => 'riproduzioni';

  @override
  String get noLikedPodcasts => 'Nessun podcast seguito';

  @override
  String get noLikedPodcastsHint =>
      'Iscriviti a un podcast dalla sua pagina per vederlo qui.';

  @override
  String get subscribe => 'Iscriviti';

  @override
  String get subscribed => 'Iscritto';

  @override
  String get unsubscribe => 'Annulla iscrizione';

  @override
  String get saveEpisode => 'Salva episodio';

  @override
  String get episodeSaved => 'Salvato';

  @override
  String get unsaveEpisode => 'Rimuovi episodio';

  @override
  String get downloadPodcast => 'Scarica Podcast';

  @override
  String get topPodcasts => 'Podcast più ascoltati';

  @override
  String get topEpisodes => 'Episodi più ascoltati';

  @override
  String get episode => 'Episodio';

  @override
  String get goToPodcast => 'Vai al Podcast';

  @override
  String get loadMoreEpisodes => 'Carica altri episodi';

  @override
  String get failedToLoadEpisode => 'Impossibile caricare l\'episodio';

  @override
  String get podcastListeningTime => 'Tempo di ascolto podcast';

  @override
  String get sleepEndOfEpisode => 'Fine episodio';

  @override
  String get showNotes => 'Note dell\'episodio';

  @override
  String get noShowNotes => 'Nessuna nota disponibile';

  @override
  String get seekBack15 => 'Indietro di 15 secondi';

  @override
  String get seekForward30 => 'Avanti di 30 secondi';

  @override
  String get autoplayLabel => 'AUTOPLAY';

  @override
  String get queueEndLabel => 'FINE CODA';

  @override
  String get autoplayActive => 'Riproduzione automatica attiva';

  @override
  String get nextEpisode => 'Prossimo episodio';

  @override
  String get noUpcomingEpisodes => 'Nessun prossimo episodio';

  @override
  String get moreFromPodcast => 'Altri episodi del podcast';

  @override
  String get episodeShort => 'EP';

  @override
  String get entityKindAlbum => 'Album';

  @override
  String get entityKindPlaylist => 'Playlist';

  @override
  String get entityKindPodcast => 'Podcast';

  @override
  String get entityKindEpisode => 'Episodio';

  @override
  String get entityKindProfile => 'Profilo';

  @override
  String get tvStageArtwork => 'Copertina';

  @override
  String get tvExitAppTitle => 'Uscire da Sonora?';

  @override
  String get tvExitAppMessage => 'La riproduzione verrà interrotta.';

  @override
  String get tvExitAppAction => 'Esci';

  @override
  String get aiDeepSeekStatusTitle => 'Motore Ask (DeepSeek)';

  @override
  String aiDeepSeekStatusProxy(int remaining, int limit) {
    return 'Sonora Cloud ($remaining/$limit crediti oggi)';
  }

  @override
  String get aiDeepSeekStatusByok => 'Chiave personale DeepSeek (Illimitato)';

  @override
  String get aiDeepSeekStatusUnconfigured =>
      'URL proxy non configurato — inserisci sotto una chiave personale o l\'URL del proxy';

  @override
  String get aiUseTasteContextTitle => 'Usa la cronologia d\'ascolto';

  @override
  String get aiUseTasteContextHint =>
      'Consenti ad Ask di leggere artisti, playlist e ascolti recenti per mix mirati';

  @override
  String get aiDropsEnabledTitle => 'Pulse Drops proattivi';

  @override
  String get aiDropsEnabledHint =>
      'Mostra schede di scoperta musicale basate sui tuoi ascolti';

  @override
  String get aiNotificationsEnabledTitle => 'Notifiche locali di Ask';

  @override
  String get aiNotificationsEnabledHint =>
      'Ricevi segnalazioni musicali periodiche anche ad app chiusa (rispetta le ore silenziose)';

  @override
  String get aiDeepSeekApiKeyTitle =>
      'Chiave API DeepSeek personale (opzionale)';

  @override
  String get aiDeepSeekApiKeyHint =>
      'Supera il limite giornaliero di crediti. Salvata solo su questo dispositivo.';

  @override
  String get aiDeepSeekApiKeySave => 'Salva chiave';

  @override
  String get aiDeepSeekApiKeyClear => 'Rimuovi chiave';

  @override
  String get aiDeepSeekApiKeySaved => 'Chiave API DeepSeek salvata';

  @override
  String get aiDeepSeekApiKeyCleared => 'Chiave API DeepSeek rimossa';

  @override
  String get aiAskProxyUrlTitle => 'URL proxy Ask (opzionale)';

  @override
  String get aiAskProxyUrlHint =>
      'Sostituisci l\'endpoint proxy predefinito di Sonora (avanzato).';

  @override
  String get aiAskProxyUrlSave => 'Salva URL proxy';

  @override
  String get aiAskProxyUrlSaved => 'URL proxy aggiornato';

  @override
  String get askNavLabel => 'Ask';

  @override
  String get askHubTitle => 'Sonora Ask';

  @override
  String get askWelcomeTitle => 'Che vibe cerchi oggi?';

  @override
  String get askHubSubtitle =>
      'Dimmi che atmosfera vuoi, un artista che ti gira in testa o lascia che dia un\'occhiata ai tuoi ascolti per creare mix, scoperte e playlist su misura.';

  @override
  String get askNewChat => 'Nuova chat';

  @override
  String get askHistoryTitle => 'Conversazioni';

  @override
  String get askHistoryEmpty => 'Nessuna conversazione';

  @override
  String get askDeleteChat => 'Elimina chat';

  @override
  String get askClearHistory => 'Cancella cronologia';

  @override
  String get askComposerHint =>
      'Chiedimi un mix per la serata, artisti simili o idee per una playlist…';

  @override
  String get askSend => 'Invia';

  @override
  String get askWebSearchChip => 'Ricerca web';

  @override
  String askQuotaBadge(int remaining, int limit) {
    return '$remaining/$limit rimasti';
  }

  @override
  String get askByokBadge => 'BYOK · Illimitato';

  @override
  String get askDropsHeader => 'Pulse Drops';

  @override
  String get askDropsEmpty =>
      'Ascolta ancora qualche brano e qui troverai spunti e scoperte fresche sui tuoi gusti.';

  @override
  String get askGuidedHeader => 'Azioni rapide';

  @override
  String get askGuidedMixTitle => 'Mix per questo momento';

  @override
  String get askGuidedMixPrompt =>
      'Fammi un mix da 15 brani in linea con quello che sto ascoltando in questo periodo.';

  @override
  String get askGuidedDiscoverTitle => 'Scopri nuovi artisti';

  @override
  String get askGuidedDiscoverPrompt =>
      'Fammi scoprire 5 artisti che potrebbero piacermi partendo dai miei ultimi ascolti.';

  @override
  String get askGuidedPlaylistTitle => 'Crea una playlist';

  @override
  String get askGuidedPlaylistPrompt =>
      'Butta giù una bella playlist sui miei gusti, così la rivedo e decido se salvarla in libreria.';

  @override
  String get askGuidedTasteTitle => 'Leggi i miei gusti';

  @override
  String get askGuidedTastePrompt =>
      'Dai un\'occhiata ai miei ascolti recenti e agli artisti più ascoltati e raccontami che profilo musicale ne esce.';

  @override
  String get askActionPlay => 'Riproduci';

  @override
  String get askActionQueue => 'Aggiungi in coda';

  @override
  String get askActionSavePlaylist => 'Salva playlist';

  @override
  String get askActionConfirmSave => 'Conferma e salva';

  @override
  String get askActionDiscard => 'Scarta';

  @override
  String get askActionOpenPlaylist => 'Apri playlist';

  @override
  String get askSavedStatus => 'Salvata';

  @override
  String get askDiscardedStatus => 'Scartata';

  @override
  String askShowAllTracks(int count) {
    return 'Mostra tutti i $count brani';
  }

  @override
  String get askShowLessTracks => 'Mostra meno';

  @override
  String get askSectionArtists => 'Artisti';

  @override
  String get askSectionAlbums => 'Album';

  @override
  String get askSectionPlaylists => 'Playlist';

  @override
  String get askSectionTracks => 'Brani';

  @override
  String get askSectionPodcasts => 'Podcast';

  @override
  String get askSectionEpisodes => 'Episodi';

  @override
  String get askPlaylistOpCreate => 'Proposta nuova playlist';

  @override
  String get askPlaylistOpAppend => 'Proposta aggiunta brani';

  @override
  String get askPlaylistOpRemove => 'Proposta rimozione brani';

  @override
  String get askSaveDialogTitle => 'Salva come playlist';

  @override
  String get askPlaylistNameLabel => 'Nome playlist';

  @override
  String askTracksCount(int count) {
    return '$count brani';
  }

  @override
  String get askSourcesLabel => 'Fonti';

  @override
  String get askErrorOffline =>
      'Sei offline. Riconnettiti per fare due chiacchiere con Ask.';

  @override
  String get askErrorNotConfigured =>
      'Ask non è ancora configurato. Controlla Impostazioni → Ask.';

  @override
  String askErrorQuotaExceeded(int limit) {
    return 'Hai finito i $limit crediti di oggi. Puoi aggiungere una chiave personale nelle Impostazioni oppure riprovare domani.';
  }

  @override
  String get askErrorFailed =>
      'Non sono riuscito a rispondere al volo — riprova tra un attimo.';

  @override
  String get askOpenSettings => 'Apri impostazioni Ask';

  @override
  String get askOpenFromSearch => 'Chiedi ad Ask';

  @override
  String get askThinkingStatus => 'Spulcio la tua libreria e il catalogo…';

  @override
  String get askStop => 'Interrompi';

  @override
  String get askCopyReply => 'Copia risposta';

  @override
  String get askCopied => 'Risposta copiata';

  @override
  String get askRegenerate => 'Rigenera';

  @override
  String get askJumpToLatest => 'Vai all\'ultimo messaggio';

  @override
  String get askActionRetry => 'Riprova';

  @override
  String get askProgressReadingProfile => 'Leggo i tuoi gusti d\'ascolto…';

  @override
  String get askProgressReadingPlaylist =>
      'Controllo i brani della tua playlist…';

  @override
  String get askProgressSearchingCatalog => 'Cerco nel catalogo…';

  @override
  String get askProgressExploringSimilar =>
      'Esploro artisti e sonorità simili…';

  @override
  String get askProgressBuildingProposal => 'Preparo le schede interattive…';

  @override
  String get askProgressFinalizing => 'Rifinisco la risposta…';

  @override
  String get askGuidedExpandPlaylistTitle => 'Espandi una playlist';

  @override
  String get askGuidedExpandPlaylistPrompt =>
      'Scegli una delle mie playlist locali e proponimi nuovi brani coerenti per espanderla senza duplicati.';

  @override
  String get askExpandSheetTitle => 'Espandi una playlist';

  @override
  String get askExpandPickPlaylist => 'Playlist';

  @override
  String get askExpandNoPlaylists => 'Non hai ancora nessuna playlist locale.';

  @override
  String get askExpandTargetLabel => 'Obiettivo';

  @override
  String get askExpandTargetAdd15 => '+15 brani';

  @override
  String get askExpandTargetReach30 => 'Porta a 30 brani';

  @override
  String get askExpandTargetReach50 => 'Porta a 50 brani';

  @override
  String get askExpandMoodLabel => 'Mood o direzione (opzionale)';

  @override
  String get askExpandMoodHint => 'es. vibe notturne più calde, più ritmo…';

  @override
  String get askExpandSubmit => 'Proponi nuovi brani';

  @override
  String askExpandPromptAdd(String name, int id, int count) {
    return 'Espandi la mia playlist \"$name\" (id $id) aggiungendo $count nuovi brani coerenti senza duplicati, e allega la scheda di proposta playlist.';
  }

  @override
  String askExpandPromptReach(String name, int id, int total) {
    return 'Espandi la mia playlist \"$name\" (id $id) fino a raggiungere $total brani totali senza duplicati, e allega la scheda di proposta playlist.';
  }

  @override
  String askExpandPromptMoodSuffix(String mood) {
    return ' Direzione: $mood.';
  }

  @override
  String get askMixSheetTitle => 'Crea un mix su misura';

  @override
  String get askMixVibeLabel => 'Atmosfera';

  @override
  String get askMixVibeChill => 'Chill / Notturno';

  @override
  String get askMixVibeFocus => 'Focus';

  @override
  String get askMixVibeEnergetic => 'Energico';

  @override
  String get askMixVibeWorkout => 'Allenamento';

  @override
  String get askMixVibeSurprise => 'Sorprendimi';

  @override
  String get askMixLengthLabel => 'Durata';

  @override
  String get askMixSourceLabel => 'Punto di partenza';

  @override
  String get askMixSourceTaste => 'I miei ascolti';

  @override
  String get askMixSourceNowPlaying => 'In riproduzione';

  @override
  String get askMixSourceDiscovery => 'Scoperte nuove';

  @override
  String get askMixSubmit => 'Genera mix';

  @override
  String askTailoredMixPrompt(int count, String vibe, String source) {
    return 'Preparami un mix da $count brani con atmosfera \"$vibe\" partendo da \"$source\", e allega la scheda interattiva del mix.';
  }

  @override
  String get askFollowUpExpand40 => 'Portalo a 40 brani';

  @override
  String askFollowUpExpand40Prompt(String title) {
    return 'Espandi il mix \"$title\" fino a 40 brani mantenendo la stessa atmosfera e allega la scheda aggiornata.';
  }

  @override
  String get askFollowUpCalmer => 'Più calmo';

  @override
  String get askFollowUpCalmerPrompt =>
      'Fammi una versione più calma e avvolgente di questo mix come scheda interattiva.';

  @override
  String get askFollowUpEnergetic => 'Più energico';

  @override
  String get askFollowUpEnergeticPrompt =>
      'Fammi una variante più energica su questi consigli con una scheda mix interattiva.';

  @override
  String get askFollowUpAddMore15 => 'Aggiungi altri 15 brani';

  @override
  String askFollowUpAddMore15Prompt(String name) {
    return 'Proponi altri 15 brani coerenti da aggiungere a \"$name\" senza ripetere quelli già suggeriti.';
  }

  @override
  String get askFollowUpMixArtists => 'Mix con questi artisti';

  @override
  String get askFollowUpMixArtistsPrompt =>
      'Crea un mix da 20 brani mescolando gli artisti che hai appena consigliato e allega la scheda del mix.';

  @override
  String get askFollowUpBestAlbums => 'I loro album migliori';

  @override
  String get askFollowUpBestAlbumsPrompt =>
      'Mostrami gli album essenziali degli artisti che hai appena consigliato nelle schede album interattive.';

  @override
  String get askFollowUpSimilarArtists => 'Artisti simili';

  @override
  String get askFollowUpSimilarArtistsPrompt =>
      'Consigliami 5 artisti simili mostrando le loro schede artista interattive.';

  @override
  String get askFollowUpTurnIntoMix => 'Trasforma in un mix';

  @override
  String get askFollowUpTurnIntoMixPrompt =>
      'Trasforma questi spunti in un mix riproducibile da 20 brani completandolo con tracce affini.';

  @override
  String get askFollowUpMixThisMood => 'Mix su questo mood';

  @override
  String get askFollowUpMixThisMoodPrompt =>
      'Crea un mix interattivo da 20 brani in linea con il profilo d\'ascolto appena descritto.';

  @override
  String get askFollowUpMorePodcasts => 'Altri simili';

  @override
  String get askFollowUpMorePodcastsPrompt =>
      'Trovami altri podcast o episodi sullo stesso tema e mostrali nelle schede interattive.';

  @override
  String get askClearHistoryConfirmTitle =>
      'Cancellare tutte le conversazioni?';

  @override
  String get askClearHistoryConfirmBody =>
      'Questo eliminerà definitivamente la cronologia di Ask su questo dispositivo.';

  @override
  String get askRemoveTrackFromCard => 'Rimuovi brano';

  @override
  String get askContextExpandPlaylist => 'Espandi con Ask';

  @override
  String get askContextSimilarArtists => 'Chiedi simili a Sonora';

  @override
  String askContextSimilarArtistPrompt(String artist) {
    return 'Consigliami 5 artisti simili a $artist e crea un mix da 15 brani sulla stessa atmosfera, allegando schede interattive di artisti e mix.';
  }

  @override
  String get askContextSimilarSongs => 'Chiedi simili a Sonora';

  @override
  String askContextSimilarSongPrompt(String title, String artist) {
    return 'Crea un mix da 15 brani ispirato a \"$title\" di $artist, con brani affini per atmosfera e stile, allegando la scheda mix interattiva.';
  }

  @override
  String askContextSimilarSongPromptNoArtist(String title) {
    return 'Crea un mix da 15 brani ispirato a \"$title\" con brani affini per atmosfera e stile, allegando la scheda mix interattiva.';
  }

  @override
  String get aaForYouSubtitle => 'Per te';

  @override
  String get aaYourMusicSubtitle => 'La tua musica';

  @override
  String get aaExploreSubtitle => 'Scopri nuova musica';

  @override
  String get aaDownloadsSubtitle => 'Musica offline';

  @override
  String get aaContinueListening => 'Riprendi l\'ascolto';

  @override
  String get aaPulseAndMixes => 'Pulse Drops e Smart Mix';

  @override
  String get aaMoodsForDrive => 'Mood per il viaggio';

  @override
  String get aaSavedEpisodes => 'Episodi salvati';

  @override
  String get aaSavedEpisodesSubtitle => 'I tuoi episodi salvati';

  @override
  String get aaPodcastsAndEpisodes => 'Podcast ed Episodi';

  @override
  String get aaSubscribedPodcasts => 'Podcast seguiti';

  @override
  String get aaDownloadedAlbums => 'Album scaricati';

  @override
  String get aaDownloadedPlaylists => 'Playlist scaricate';

  @override
  String get aaDownloadedPodcasts => 'Podcast scaricati';

  @override
  String get aaDownloadedTracks => 'Brani scaricati';

  @override
  String get aaSingleTracks => 'Brani singoli';

  @override
  String get aaLocalLibraryMatches => 'Nella tua libreria';

  @override
  String get aaOfflineExploreTitle => 'Sei offline';

  @override
  String get aaOfflineExploreSubtitle =>
      'Apri Download per ascoltare la musica salvata';

  @override
  String get aaLinkedSourceSpotify => 'Spotify';

  @override
  String get aaLinkedSourceYoutube => 'YouTube';

  @override
  String get aaLocalPlaylistSubtitle => 'Playlist locale';

  @override
  String get aaLikedPlaylistSubtitle => 'Playlist salvata';

  @override
  String get aaPulseDropSubtitle => 'Sonora Pulse Drop';

  @override
  String get aaAskMixSubtitle => 'Mix Sonora Ask';

  @override
  String get aaShuffleOn => 'Casuale attivo';

  @override
  String get aaRepeatAll => 'Ripeti tutto';

  @override
  String get aaRepeatOne => 'Ripeti uno';

  @override
  String get aaLike => 'Mi piace';

  @override
  String get aaUnlike => 'Rimuovi Mi piace';

  @override
  String get aaStartRadio => 'Avvia radio';

  @override
  String get aaRewind10 => 'Indietro 10s';

  @override
  String get aaForward30 => 'Avanti 30s';

  @override
  String get aaSaveEpisode => 'Salva episodio';

  @override
  String get aaUnsaveEpisode => 'Rimuovi episodio salvato';

  @override
  String aaPlaybackSpeed(String rate) {
    return 'Velocità ${rate}x';
  }

  @override
  String get aaErrorOffline => 'Nessuna connessione Internet';

  @override
  String get aaErrorPlaybackFailed => 'Impossibile riprodurre questo brano';

  @override
  String get trayPlaying => 'In riproduzione';

  @override
  String get trayPaused => 'In pausa';

  @override
  String get trayEpisode => 'Episodio';

  @override
  String get trayNothingPlaying => 'Nessun brano in riproduzione';

  @override
  String get trayPlay => 'Riproduci';

  @override
  String get trayPause => 'Pausa';

  @override
  String get trayPrevious => 'Precedente';

  @override
  String get trayNext => 'Successivo';

  @override
  String get trayLikeTrack => 'Mi piace';

  @override
  String get traySaveEpisode => 'Salva episodio';

  @override
  String get trayRepeat => 'Ripeti';

  @override
  String get trayUpNext => 'In coda';

  @override
  String get traySleepOff => 'Disattivato';

  @override
  String get traySleepEndOfTrack => 'Fine brano';

  @override
  String traySleepMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get trayVolume => 'Volume';

  @override
  String get trayMute => 'Silenzia audio';

  @override
  String get trayQuickOpen => 'Vai a';

  @override
  String get trayShowWindow => 'Mostra Sonora';

  @override
  String get trayHideWindow => 'Nascondi nella tray';

  @override
  String get trayQuit => 'Esci da Sonora';

  @override
  String get trayResumeLast => 'Riprendi riproduzione';

  @override
  String get trayShuffleLiked => 'Casuale nei preferiti';

  @override
  String get navYtMusic => 'YT Music';

  @override
  String get ytmLibraryTitle => 'YouTube Music';

  @override
  String get ytmSignInTitle => 'Collega la tua libreria YouTube Music';

  @override
  String get ytmSignInSubtitle =>
      'Accedi con il tuo account Google per esplorare playlist, brani piaciuti, album, artisti seguiti e podcast, e sincronizzare le modifiche su YouTube Music.';

  @override
  String get ytmAll => 'Tutto';

  @override
  String get ytmFilterHint => 'Filtra libreria…';

  @override
  String get ytmSortBy => 'Ordina per';

  @override
  String get ytmEmptyTitle => 'Nessun contenuto qui';

  @override
  String get ytmEmptySubtitle =>
      'Gli elementi salvati o creati su YouTube Music appariranno qui.';

  @override
  String get ytmLoadMore => 'Carica altri';

  @override
  String get ytmRefresh => 'Aggiorna';

  @override
  String get ytmNewPlaylist => 'Nuova playlist';

  @override
  String get ytmCreatePlaylistTitle => 'Nuova playlist YouTube Music';

  @override
  String get ytmPlaylistNameLabel => 'Nome playlist';

  @override
  String get ytmPlaylistDescriptionLabel => 'Descrizione (opzionale)';

  @override
  String get ytmPlaylistPrivacyLabel => 'Visibilità';

  @override
  String get ytmPrivacyPrivate => 'Privata';

  @override
  String get ytmPrivacyUnlisted => 'Non in elenco';

  @override
  String get ytmPrivacyPublic => 'Pubblica';

  @override
  String get ytmRenamePlaylist => 'Rinomina playlist YT Music';

  @override
  String get ytmEditPlaylist => 'Modifica playlist YT Music';

  @override
  String get ytmDeletePlaylist => 'Elimina playlist YT Music';

  @override
  String get ytmDeletePlaylistConfirm =>
      'Eliminare questa playlist da YouTube Music? L\'operazione non può essere annullata.';

  @override
  String get ytmAddToPlaylist => 'Aggiungi a playlist YT Music';

  @override
  String get ytmRemoveFromPlaylist => 'Rimuovi da playlist YT Music';

  @override
  String get ytmRemoveFromHistory => 'Rimuovi dalla cronologia YT Music';

  @override
  String get ytmSectionTitle => 'YouTube Music';

  @override
  String get ytmLikeSong => 'Mi piace su YT Music';

  @override
  String get ytmRemoveLike => 'Rimuovi Mi piace su YT Music';

  @override
  String get ytmSubscribeArtist => 'Segui su YT Music';

  @override
  String get ytmUnsubscribeArtist => 'Non seguire su YT Music';

  @override
  String get ytmSaveAlbum => 'Salva album nella libreria YT Music';

  @override
  String get ytmRemoveAlbum => 'Rimuovi album dalla libreria YT Music';

  @override
  String get ytmSavePlaylist => 'Salva playlist nella libreria YT Music';

  @override
  String get ytmRemovePlaylist => 'Rimuovi playlist dalla libreria YT Music';

  @override
  String get ytmSavePodcast => 'Salva podcast nella libreria YT Music';

  @override
  String get ytmRemovePodcast => 'Rimuovi podcast dalla libreria YT Music';

  @override
  String get ytmActionFailed =>
      'Impossibile aggiornare la libreria YouTube Music';

  @override
  String get ytmSongLiked => 'Aggiunto ai Mi piace su YouTube Music';

  @override
  String get ytmSongUnliked => 'Mi piace rimosso da YouTube Music';

  @override
  String get ytmArtistSubscribed => 'Iscrizione aggiunta su YouTube Music';

  @override
  String get ytmArtistUnsubscribed => 'Iscrizione rimossa da YouTube Music';

  @override
  String get ytmSavedToLibrary => 'Salvato nella libreria YouTube Music';

  @override
  String get ytmRemovedFromLibrary => 'Rimosso dalla libreria YouTube Music';

  @override
  String get ytmPlaylistCreated => 'Playlist YT Music creata';

  @override
  String get ytmPlaylistRenamed => 'Playlist YT Music rinominata';

  @override
  String get ytmPlaylistUpdated => 'Playlist YT Music aggiornata';

  @override
  String get ytmPlaylistDeleted => 'Playlist YT Music eliminata';

  @override
  String get ytmAddedToPlaylist => 'Aggiunto alla playlist YT Music';

  @override
  String get ytmRemovedFromPlaylist => 'Rimosso dalla playlist YT Music';

  @override
  String get ytmRemovedFromHistory => 'Rimosso dalla cronologia YT Music';

  @override
  String get aaYtmLibrarySubtitle => 'La tua libreria YouTube Music';

  @override
  String get aaYtmLikedSongsSubtitle => 'Piaciuti su YouTube Music';

  @override
  String get suggestedSongs => 'Brani consigliati';

  @override
  String get suggestedSongsEmpty =>
      'Nessun suggerimento disponibile al momento';

  @override
  String get removeFromHistory => 'Rimuovi dalla cronologia';

  @override
  String get removedFromHistory => 'Rimosso dalla cronologia';

  @override
  String removedItemsFromHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi rimossi dalla cronologia',
      one: '1 elemento rimosso dalla cronologia',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'Annulla';

  @override
  String get selectItems => 'Seleziona elementi';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selezionati',
      one: '1 selezionato',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Seleziona tutto';

  @override
  String get deselectAll => 'Deseleziona tutto';

  @override
  String historyCountTotal(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total elementi in cronologia',
      one: '1 elemento in cronologia',
    );
    return '$_temp0';
  }

  @override
  String historyShowingOf(int shown, int total) {
    return 'Mostrati $shown di $total';
  }

  @override
  String get loadMore => 'Carica altri';

  @override
  String get historyToday => 'Oggi';

  @override
  String get historyYesterday => 'Ieri';

  @override
  String get historyLast7Days => 'Ultimi 7 giorni';

  @override
  String get historyThisMonth => 'Questo mese';

  @override
  String get clearHistoryLastHour => 'Ultima ora';

  @override
  String get clearHistoryLast24Hours => 'Ultime 24 ore';

  @override
  String get clearHistoryLast7Days => 'Ultimi 7 giorni';

  @override
  String clearHistoryAll(int count) {
    return 'Tutta la cronologia ($count)';
  }

  @override
  String get librarySourceLocal => 'Locale';

  @override
  String get profileAndSettings => 'Profilo e impostazioni';

  @override
  String get profileGuestLabel => 'Ospite';

  @override
  String get accountGuestHint =>
      'Accedi per sincronizzare la tua libreria YouTube Music';

  @override
  String get statsHourlyDistribution => 'Distribuzione oraria (24h)';

  @override
  String get statsWeeklyDistribution => 'Distribuzione settimanale';

  @override
  String get statsPeriod7Days => 'Ultimi 7 giorni';

  @override
  String get statsPeriod30Days => 'Ultimi 30 giorni';

  @override
  String get statsPeriodThisYear => 'Quest\'anno';

  @override
  String get statsPeriodAllTime => 'Sempre';

  @override
  String get statsNoDataForPeriod => 'Nessun ascolto in questo periodo';

  @override
  String get statsNoDataForPeriodHint =>
      'Prova a selezionare un periodo più ampio qui sopra.';

  @override
  String get statsTotalPlays => 'Ascolti';

  @override
  String get statsUniqueTracks => 'Brani';

  @override
  String get statsUniqueArtists => 'Artisti';

  @override
  String get statsActiveDays => 'Giorni attivi';

  @override
  String get statsActivityDaily => 'Attività giornaliera';

  @override
  String get statsActivityMonthly => 'Attività mensile';

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String statsInsightYearBadge(int year) {
    return 'Wrapped $year';
  }

  @override
  String get viewSongCredits => 'Mostra crediti brano';

  @override
  String get songCredits => 'Crediti brano';

  @override
  String get songCreditsUnavailable =>
      'Nessun credito disponibile per questo brano';

  @override
  String get songCreditsLoadFailed =>
      'Impossibile caricare i crediti del brano';

  @override
  String get retryFailedDownloads => 'Riprova falliti';

  @override
  String get searchDownloadsHint => 'Cerca nei download...';

  @override
  String get clearFilters => 'Rimuovi filtri';

  @override
  String get downloadsStorageBreakdown => 'Spazio occupato';

  @override
  String get openDownloadFolder => 'Apri cartella download';

  @override
  String episodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodi',
      one: '1 episodio',
    );
    return '$_temp0';
  }
}
