/// All user-visible strings in one place for easy localisation.
class AppStrings {
  AppStrings._();

  // ── HOME ──
  static const String appName = "Fin Tobis?";
  static const String appTagline = "Fin wsel Tobis";
  static const String hWho = "Ach tkon?";
  static const String hRiderTitle = "Wach rakb Tobis";
  static const String hRiderSub = "Partaji localisation bach itl3 lokhrin";
  static const String hRiderBadge = "Rakeb";
  static const String hWaiterTitle = "Katsna Tobis";
  static const String hWaiterSub = "Chof tobisat li kaynin o ch7al dlwe9t bach yoslo";
  static const String hWaiterBadge = "Katsna";
  static const String appVersion = "Agadir Bus • v1.0";

  // ── NEW UI UNIFIED STRINGS (Darija) ──
  static const String navMap = "Lkharita";
  static const String navLines = "Lkhotot";
  static const String navRakeb = "Rakeb";

  static const String titleAgadirTransit = "Fin Tobis?";
  
  // Lines Tab
  static const String linesNearbyTransits = "TOBISAT LI 9RAB";
  static const String linesTransitAlert = "NTIIBAH / ALERTE";
  static const String linesAlertText = "Tari9 m9to3a f Avenue Mohammed V. Tsnaw retard f Ligne 22.";
  static const String linesCurrentlyAt = "Rah f ";
  static const String linesMins = "MINS";
  static const String linesLive = "LIVE";

  // Rakeb Tab
  static const String rakebPartajiLoc = "Partaji Localisation";
  static const String rakebShareDesc = "Partaji lblasa dyalek d tobis m3a nas lokhrin.";
  static const String rakebCurrentLine = "LIGNE DYALEK";
  static const String rakebOnBoard = "Rak rakb(a) f tobis. Bda partaji localisation bach itl3 l nas lokhrin.";
  static const String rakebStartSharing = "Bda lpartage";
  static const String rakebStopSharing = "7bes lpartage";
  static const String rakebValidateTicket = "SCANNI LWR9A";
  static const String rakebCamera = "Camera";
  static const String rakebScanQr = "Scanni lwr9a";
  static const String rakebGallery = "Gallery";
  static const String rakebUpload = "Telle3 tsowira";
  static const String rakebAnonymousInfo = "Localisation dyalek katpartaja bchkel anonyme. Katbiyn ghir tobis f lkharita.";

  // Map Tab
  static const String mapSearchLine = "9leb 3la ligne wla lblasa...";
  static const String mapLiveTraffic = "LIVE TRAFFIC";
  static const String mapKatsnaTobis = "Katsna Tobis";
  static const String mapTrackNearby = "Tbe3 tobisat li 9rab";
  static const String mapWachRakb = "Wach rakb Tobis";
  static const String mapShareRide = "Partaji localisation";

  // ── TICKET SCAN ──
  static const String tsTitle = "3afak khtar achmen Nmra";
  static const String tsHeader = "Rak rakb Tobis";
  static const String tsDesc = "Khtar achmen Ligne bach t partaji localisation m3a li kaytsna tobis .";
  static const String tsBusLine = "Nmra d Tobis";
  static const String tsBtnStart = "Bda partaji Localisation";
  static const String tsOrScan = "Ola scanni lwr9a";
  static const String tsBtnCam = "Camera";
  static const String tsBtnGal = "Tsawer";
  static const String tsLoading = "ticket kay t9ra …";
  static const String tsErrNotFound = "Lwr9a mat9ratch , 3afak khtar nmra f lista";
  static const String tsErrFailed = "Lwr9a mat9ratch , 3afak khtar nmra f lista";

  // ── BUS SHARING (RIDER) ──
  static const String shTitle = "Partaji Localisation";
  static const String shLive = "LIVE";
  static const String shOffline = "OFFLINE";
  static const String shBtnStop = "Stop lpartage";
  static const String shBtnStart = "Bda lpartage";
  static const String shBroadcasting = "LIVE";
  static const String shNearest = "A9rab Plaka";
  static const String shHeading = "Ha howa 9rib";
  static const String shIdleTitle = "Partaji li kaytsna f lplaka";
  static const String shIdleDesc = "Mli kat partaji localisation, nas li kaytsnaw f lpalaka i9do i3rfo ch7al dyal lw9t bach yosl tobis";
  static const String shErrPermPerm = "Location permission is permanently denied. Please enable it in your device settings.";
  static const String shErrPerm = "Location permission was denied. Please grant permission to share your location.";
  static const String shErrGps = "Lost GPS signal. Sharing has been stopped. Please try again.";
  static const String shTerminus = "Wselti  terminus: {stopName}. Stop lpartage d localisation.";
  static const String shAutoStopIdle = "Tobis ma tharrek ch'I, l'partage tw9af 3la 7sab.";
  static const String shNotNearStop = "Rak(i) machi 7da tobis";
  static const String shNotNearStopDesc = "Rak(i) b3id 3la a9rab plaka. Bghiti tkmml partaji localisation?";
  static const String shNotNearStopConfirm = "Ih, kmml";
  static const String shNotNearStopCancel = "La, rje3";
  static const String trRefreshTip = "Jded localisation";
  static const String trRefreshDone = "Localisation tjded";

  // ── BUS TRACKING (WAITER) ──
  static const String trTitle = "Agadir Bus";
  static const String trSelLine = "Khtar nmra d tobis";
  static const String trDirection = "DIRECTION";
  static const String trStopNearest = "A9rab plaka";
  static const String trStopSelected = "Khtar lplaka";
  static const String trStopFar = "Rak(i) b3id 3la lplaka. khtar manuallement.";
  static const String trBtnChange = "chonji";
  static const String trStopsCount = "stops";
  static const String trPickerTitle = "Khtar(i) lplaka";
  static const String trActive = "Tobisat Li khdamin";
  static const String trErrDb = "3endek mochkil fel connexion.";
  static const String trErrGps = "Khdem GPS bach tchof fin wsel tobis.";
  static const String trEmptyTitle = "Ta tobis daba";
  static const String trEmptyDesc = "Ta tobis ma partaji localisation dyalo.";
  static const String trEmptyDescNoBuses = "Daba ma kayn ta tobis f had ligne.\nRja3 men b3d chwiya 🙏";
  static const String trEmptyDescDirection = "Ma kayn ta tobis f had ljiha.\nJereb ljiha lokhra 👆";
  static const String trEmptyTitleDirection = "Walou f had ljiha";
  static const String trBtnRefresh = "Refresh";
  static const String trSimBadge = "SIMULATED";
  static const String trLiveDot = "LIVE";
  static const String trYourStop = "Lplaka dyalk";

  // ── TIME & ETA ──
  static const String timeArriving = "9rib!";
  static const String timeOver1h = "> 1 hr";
  static const String timeMin = "min";
  static const String timeJustNow = "Yalah daba";
  static const String timeMinAgo = "D9i9a daba";
  static const String timeHrAgo = "hr ago";
  static const String timeLongAgo = "Moda hadi";


}
