// The words x-ray mode shows beside each section. PURE DART.
//
// Written by hand, so each line says something true about its section. `test/xray_test.dart`
// keeps them honest: every widget name in a label has to appear in the file the entry points to,
// so a rename or a removed widget fails the test until the label is fixed.

/// One label. [label] is widget names joined by `›`, from the outside in.
class XrayEntry {
  const XrayEntry(this.label, this.file);

  final String label;

  /// Where those widgets are used, as a path under `lib/`.
  final String file;

  static final RegExp _name = RegExp(r'_?[A-Z][A-Za-z0-9]*');

  /// The widget names in [label], for example `Stack`, `CustomPaint`, `_ShaderPainter`.
  List<String> get names => <String>[
    for (final match in _name.allMatches(label)) match[0]!,
  ];
}

abstract final class Xray {
  // The shell, on every page.
  static const XrayEntry topBar = XrayEntry(
    'TopBar › BarGlass › Wordmark › Text',
    'shell/top_bar.dart',
  );
  static const XrayEntry bottomBar = XrayEntry(
    'BottomBar › BarGlass › MarkedRow › SiteIcon',
    'shell/bottom_bar.dart',
  );
  static const XrayEntry footer = XrayEntry(
    'Footer › GroundBlock › TextLink › FlutterTile',
    'shell/footer.dart',
  );

  // Home.
  static const XrayEntry hero = XrayEntry(
    'HeroSection › GroundBlock › StretchTitle › AppReel',
    'pages/home/hero_section.dart',
  );
  static const XrayEntry proof = XrayEntry(
    'PlayGrid › Reveal › SiteLink › AppIcon',
    'pages/home/play_grid.dart',
  );
  static const XrayEntry homeWork = XrayEntry(
    'WorkSection › ProjectBlock › GroundBlock › StretchTitle',
    'pages/home/work_section.dart',
  );
  static const XrayEntry homeServices = XrayEntry(
    'ServicesSection › _ServiceRow › SiteLink › ProjectIcon',
    'pages/home/services_section.dart',
  );
  static const XrayEntry homeAbout = XrayEntry(
    'AboutSection › GroundBlock › StretchTitle',
    'pages/home/about_section.dart',
  );
  static const XrayEntry cta = XrayEntry(
    'CtaBand › GroundBlock › StretchTitle › CopyButton',
    'pages/shared/cta_band.dart',
  );

  // Work.
  static const XrayEntry workHeader = XrayEntry(
    'WorkPage › PageHeader › FilterTrack',
    'pages/work/work_page.dart',
  );
  static const XrayEntry workTiles = XrayEntry(
    'AnimatedSize › AnimatedSwitcher › Reveal › ProjectTile',
    'pages/work/work_page.dart',
  );
  static const XrayEntry playTable = XrayEntry(
    'PlayTable › SiteLink › ListingIcon',
    'pages/work/play_table.dart',
  );

  // A case study.
  static const XrayEntry caseHeader = XrayEntry(
    'CaseHeader › GroundBlock › CaseTitle › CaseButton',
    'pages/case_study/case_header.dart',
  );
  static const XrayEntry caseDid = XrayEntry(
    'CaseWork › StickyBox › SwipingScreen',
    'pages/case_study/case_work.dart',
  );
  static const XrayEntry caseBuilt = XrayEntry(
    '_BuiltWith › Heading › StackChips',
    'pages/case_study/case_work.dart',
  );
  static const XrayEntry caseScreens = XrayEntry(
    'CaseShot › PhoneShot › PhoneBody',
    'pages/case_study/case_screens.dart',
  );
  static const XrayEntry caseNeed = XrayEntry(
    'CaseNeed › GroundBlock › CaseButton',
    'pages/case_study/case_next.dart',
  );

  static const XrayEntry caseNeighbours = XrayEntry(
    'CaseNeighbours › GroundBlock › SiteLink › CutScreens',
    'pages/case_study/case_next.dart',
  );

  // Services, About, CV, Contact, not found.
  static const XrayEntry servicesList = XrayEntry(
    'ServicesStage › StageGround › StageList › StagePills',
    'pages/services/services_stage.dart',
  );
  static const XrayEntry servicesDemo = XrayEntry(
    'ActiveWhenVisible › FocusTraversalGroup › StudioPhone',
    'pages/services/services_stage.dart',
  );
  static const XrayEntry aboutHeader = XrayEntry(
    'AboutHeader › GroundBlock › StretchTitle › PhoneFan',
    'pages/about/about_header.dart',
  );
  static const XrayEntry aboutSummary = XrayEntry(
    '_Summary › ReadingPart › ReadingRow',
    'pages/about/about_page.dart',
  );
  static const XrayEntry aboutExperience = XrayEntry(
    '_Experience › ReadingRow › _Role › Points',
    'pages/about/about_page.dart',
  );
  static const XrayEntry aboutSkills = XrayEntry(
    '_Skills › PartTitle › ReadingRow',
    'pages/about/about_page.dart',
  );
  static const XrayEntry aboutEducation = XrayEntry(
    '_EducationPart › ReadingRow › TextLink',
    'pages/about/about_page.dart',
  );
  static const XrayEntry aboutResearch = XrayEntry(
    '_Research › ReadingRow › Points',
    'pages/about/about_page.dart',
  );
  static const XrayEntry aboutLinks = XrayEntry(
    '_LanguagesAndLinks › _ShortList › TextLink',
    'pages/about/about_page.dart',
  );
  static const XrayEntry cvHeader = XrayEntry(
    'CvCover › GroundBlock › CoverLetters › PrimaryButton',
    'pages/cv/cv_header.dart',
  );
  static const XrayEntry cvRoles = XrayEntry(
    '_Roles › _CvPart › _CvRow',
    'pages/cv/cv_page.dart',
  );
  static const XrayEntry cvEducation = XrayEntry(
    '_CvEducation › _CvPart › Heading',
    'pages/cv/cv_page.dart',
  );
  static const XrayEntry cvSkills = XrayEntry(
    '_CvSkills › _CvPart › PartTitle',
    'pages/cv/cv_page.dart',
  );
  static const XrayEntry contactHeader = XrayEntry(
    'GroundBlock › StepSlide › StretchTitle',
    'pages/contact/brief_builder.dart',
  );
  static const XrayEntry contactForm = XrayEntry(
    'StepSlide › AnswerGrid › SiteTextField › StickyFoot',
    'pages/contact/brief_builder.dart',
  );
  static const XrayEntry contactSide = XrayEntry(
    'StepSlide › BriefSummary › GhostButton › CopyButton',
    'pages/contact/brief_builder.dart',
  );
  static const XrayEntry contactDirect = XrayEntry(
    'DirectWays › TextLink › CopyButton',
    'pages/contact/direct_ways.dart',
  );
  static const XrayEntry notFound = XrayEntry(
    'NotFoundPage › GroundBlock › StretchTitle › PrimaryButton',
    'pages/not_found/not_found_page.dart',
  );

  /// Every entry, so the test can check them all.
  static const List<XrayEntry> all = <XrayEntry>[
    topBar,
    bottomBar,
    footer,
    hero,
    proof,
    homeWork,
    homeServices,
    homeAbout,
    cta,
    workHeader,
    workTiles,
    playTable,
    caseHeader,
    caseDid,
    caseBuilt,
    caseScreens,
    caseNeed,
    caseNeighbours,
    servicesList,
    servicesDemo,
    aboutHeader,
    aboutSummary,
    aboutExperience,
    aboutSkills,
    aboutEducation,
    aboutResearch,
    aboutLinks,
    cvHeader,
    cvRoles,
    cvEducation,
    cvSkills,
    contactHeader,
    contactForm,
    contactSide,
    contactDirect,
    notFound,
  ];
}
