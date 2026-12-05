# Graph Report - Recolly  (2026-12-05)

## Corpus Check
- 487 files · ~179,093 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 76 file(s) not represented in the graph (top: (none) 12, .xml 11, .xcconfig 8)

## Summary
- 5460 nodes · 10873 edges · 249 communities (191 shown, 58 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 677 edges (avg confidence: 0.92)
- Token cost: 337,087 input · 0 output

## Community Hubs (Navigation)
- Week Calendar Page
- App Shell & Biorhythm Page
- Sleep & Biorhythm API
- Client Mock Repositories
- Calendar Sync & Schedule Guard
- Auth & Today Widgets
- Gemini OCR & LLM Clients
- Sleep/Today/Notification Screens
- Chronotype Client Models
- Sleep Client Models
- Brutal Buttons & Badges
- Todo API & CP-SAT Imports
- Quote Evaluation Script
- Biorhythm Service
- Project Docs: Rules, Sleep Model, README
- Ollama Client & Reminder Tests
- Event API
- Health Profile API
- Sleep Profile Page
- DB Models & Enums
- Chronotype Estimation
- Alertness Score Card
- Synthetic Timetable Generator
- Schedule API
- Schedule Client Models
- Voice Input Page
- Day Energy Model
- Client Repositories
- Native Platform Runners
- CP-SAT Scheduler
- Sync Lab Script
- Mascot & Custom Painters
- MCTQ Questionnaire
- Calendar Push Page
- OCR Parsing & Prompt Guard
- Calendar API
- Google Sign-in & Sync Push
- Theme Colors
- Personal Page
- Google OAuth Client
- Theme Typography & Tokens
- Todo List Page
- Client DTO Models
- JWT Security & Config
- Gemini OCR Eval
- Notifications Data
- Todo
- Add Flow Test
- Edit Fields
- Timetable Api
- Test Ocr Api
- Register Screen
- Api Client
- Google Smoke
- Motivation Dialog
- My Application
- Brutal Bottom Nav Bar
- App Repositories
- Ocr Eval
- Test Calendar Api
- Barchat
- Reminder Api
- Google Calendar Sheet
- Json Utils
- Test Schedule Api
- Auth Gate
- Inset Text Field
- Scan Result Page
- Voice Jobs
- Http Transport
- App Palette
- Brutal Confirm Table
- Edit Subject Sheet
- Errors
- Kaggle Ollama
- Event Detail Page
- Sleep Log Form Page
- Sleep Page
- Todo Form Page
- Models Test
- Api Exception
- Event
- Timetable Import Page
- Win32 Window
- Test Reminders
- Voice Api
- Timeline
- Todo Parser
- Enums
- Timetable
- Test Db Session
- Redis Client
- Sleep Data
- Auth Controller
- Scan Page
- Calendar Autopush
- Conftest
- Time Parser
- Subject Form Page
- Event Edit Sheet
- Auth Sheet Layout
- Today Timeline
- Batch Test
- User
- Push
- Test Voice Api
- Transcriber
- Notifications Page
- Calendar Sync
- Reminder
- Flutter Window
- Notebook Report
- Fake Transport
- App Typography
- Readme
- Today Format
- Sleep Page Test
- Redis Client 2
- Calendar Sync 2
- Fake Google
- Animated Splash
- Test Sleep Api
- Ocr Api
- User 2
- Auth Controller Test
- Win32 Window 2
- Api-V1
- Time Parser 2
- Sleep Repository
- App Sounds
- Confetti Burst
- Cmakelists
- Pubspec
- Docker-Compose
- Api-V1 2
- Time Parser 3
- Test Ocr Eval
- Utils
- System Api
- Test Advice
- Readme 2
- Test Event Api
- Deps
- Brutal Press Feedback
- Notifications Personal Test
- Test Voice Api 2
- Main
- Auth
- Api-V1 3
- Reminders
- Sleep Screens Layout Test
- Calendar Sync Repository
- Event Repository
- Timetable Repository
- Pubspec 2
- Manifest
- Docker-Compose 2
- Base Repository
- Generated Plugin Registrant
- Reminder Repository
- Win32 Window 3
- Send Reminders
- Docker-Compose 3
- Api-V1 4
- Voice-Pipeline
- Ocr-Pipeline
- Test Calendar Api 2
- Flutter Native Splash
- Docker-Compose 4
- Api-V1 5
- Scheduler
- Plan 2026-11-14
- Todo 2
- Requirements
- Test Todo Api
- Pubspec 3
- Auth Screens Test
- Docker-Compose 5
- Docker-Compose 6
- Docker-Compose 7
- Notes 2026-11-19
- Test Timetable Api
- Google Smoke 2
- Pubspec 4
- Docker-Compose 8
- Todo Parser 2
- Test User Api
- Analysis Options
- Api Config
- Docker-Compose 9
- Docker-Compose 10
- Notes 2026-11-18
- Notes 2026-11-19 2
- Voice Demo
- Pubspec 5
- Pubspec 6
- Week Calendar Page
- Pubspec 7
- Index
- Win32 Window 4
- Ocr Eval 2
- Mainactivity
- Test Reminders 2
- Ofl
- Readme 3
- Readme 4
- Pyproject
- Readme 5

## God Nodes (most connected - your core abstractions)
1. `User` - 117 edges
2. `Event` - 74 edges
3. `Session` - 73 edges
4. `ApiError` - 52 edges
5. `now_utc()` - 50 edges
6. `GoogleClient` - 48 edges
7. `Todo` - 39 edges
8. `response_context()` - 37 edges
9. `generate()` - 37 edges
10. `Base` - 35 edges

## Surprising Connections (you probably didn't know these)
- `Google Calendar preview-then-select push demo` --semantically_similar_to--> `One-way Google Calendar sync (app -> Google, busy-time read)`  [INFERRED] [semantically similar]
  docs/Script2.md → README.md
- `Planned tech stack (FastAPI, PostgreSQL, Flutter, CP-SAT, Vintern, PhoWhisper, Gemini, Kubernetes)` --conceptually_related_to--> `System architecture (Flutter app, FastAPI /api/v1, PostgreSQL, Redis, Kaggle, FCM, Gemini)`  [AMBIGUOUS]
  .claude/CLAUDE.md → README.md
- `test_delete_me_revokes_google_and_removes_the_account()` --uses--> `Base`  [INFERRED]
  server/tests/test_user_api.py → server/app/db/base.py
- `handler()` --indirect_call--> `status()`  [INFERRED]
  server/tests/test_ocr_api.py → server/app/service/calendar_sync.py
- `thursday()` --indirect_call--> `auth()`  [INFERRED]
  server/tests/test_sleep_api.py → server/tests/conftest.py

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Questionnaire -> 2PM -> predicted KSS -> CP-SAT -> Google Calendar flow** — docs_api_v1_chronotype_assess, docs_api_v1_two_process_sleep_model, docs_api_v1_biorhythm_endpoint, docs_api_v1_schedule_generate, docs_api_v1_calendar_endpoints [EXTRACTED 1.00]
- **AI produces draft, user reviews before save (async job pattern)** — docs_ocr_pipeline_async_ocr_job, docs_voice_pipeline_voice_jobs, docs_voice_pipeline_draft_not_saved, docs_api_v1_ocr_endpoints, docs_api_v1_voice_endpoints [INFERRED 0.85]
- **Voice request pipeline (API -> jobs -> ASR -> LLM -> time rules)** — docs_voice_pipeline_voice_api, docs_voice_pipeline_voice_jobs, docs_voice_pipeline_phowhisper_transcriber, docs_voice_pipeline_voice_todo_parser, docs_voice_pipeline_vietnamese_time_parser [EXTRACTED 1.00]
- **muMCTQ -> phi -> 2PM -> KSS -> golden hours -> CP-SAT pipeline** — docs_sleep_model_mctq_quiz, docs_sleep_model_circadian_phase_phi, docs_sleep_model_two_process_model, docs_sleep_model_alertness_kss, docs_sleep_model_golden_hours, readme_cpsat_scheduler [EXTRACTED 1.00]
- **Figma-to-Flutter design alignment (variables, tokens, widgets, Code Connect)** — docs_figma_sync_plan_figma_variables, docs_figma_design_rules_design_tokens, docs_figma_design_rules_brutal_widgets, docs_figma_sync_plan_code_connect [INFERRED 0.85]
- **AI services on Kaggle GPU via tunnel** — readme_voice_pipeline, readme_motivation_quotes, readme_kaggle_tunnel, readme_server_env [EXTRACTED 1.00]
- **Google Calendar one-way push sync flow** — server_docs_calendar_sync_g6_connect, server_docs_calendar_sync_g9_sync_check, server_docs_calendar_sync_g2_sync, server_docs_calendar_sync_autopush_after_commit, server_docs_calendar_sync_calendar_maintenance_job, server_docs_calendar_sync_sync_status [EXTRACTED 1.00]
- **CP-SAT scheduler constraints B1-B3** — server_docs_plan_2026_11_14_b1_deadline_buffer, server_docs_plan_2026_11_14_b2_blocked_windows, server_docs_plan_2026_11_14_b3_max_hard_blocks, server_docs_scheduler_objective_cost [INFERRED 0.85]
- **Voice pipeline evaluation methodology** — server_notebooks_todo_baseline_ladder, server_notebooks_todo_word_error_rate, server_notebooks_todo_confidence_interval_95, server_notebooks_todo_paired_bootstrap, server_readme_task_success_rate, server_notebooks_data_recording_script_sentence_tags [INFERRED 0.85]
- **Windows Flutter desktop build pipeline** — client_windows_runner_cmakelists_runner_executable, client_windows_flutter_cmakelists_flutter_wrapper_app, client_windows_flutter_cmakelists_flutter_interface_library, client_windows_flutter_cmakelists_flutter_assemble [EXTRACTED 1.00]
- **Mock vs real backend configuration** — client_readme_use_mock_api, client_readme_api_base_url, client_lib_data_readme_apprepositories, client_lib_data_readme_mock_repositories [INFERRED 0.85]

## Communities (249 total, 58 thin omitted)

### Community 0 - "Week Calendar Page"
Cohesion: 0.02
Nodes (96): applying, applySchedule, bandLabel, bandLegend, blockContent, blockHeight, blockTop, build (+88 more)

### Community 1 - "App Shell & Biorhythm Page"
Cohesion: 0.03
Nodes (63): build, createState, didChangePlatformBrightness, dispose, initState, _onThemeChanged, RecollyApp, _RecollyAppState (+55 more)

### Community 2 - "Sleep & Biorhythm API"
Cohesion: 0.05
Nodes (29): get_biorhythm(), _interval(), point_out(), window_out(), get_home_overview(), create_sleep_log(), _date_range(), delete_sleep_log() (+21 more)

### Community 3 - "Client Mock Repositories"
Cohesion: 0.03
Nodes (78): apply, assessChronotype, _at, _blocks, check, connect, createEvent, createSleepLog (+70 more)

### Community 4 - "Calendar Sync & Schedule Guard"
Cohesion: 0.06
Nodes (35): now_utc(), EventKind, EventSource, SyncMode, SyncStatus, Event, EventRepository, check_before_push() (+27 more)

### Community 5 - "Auth & Today Widgets"
Cohesion: 0.03
Nodes (62): actionLabel, AuthDivider, AuthSwitchPrompt, AuthTextLink, build, _DividerLine, label, onTap (+54 more)

### Community 6 - "Gemini OCR & LLM Clients"
Cohesion: 0.05
Nodes (19): GeminiBadReply, GeminiClient, GeminiError, GeminiRejected, GeminiUnavailable, reply_text(), GeminiReader, process_job() (+11 more)

### Community 7 - "Sleep/Today/Notification Screens"
Cohesion: 0.04
Nodes (54): build, CalendarPage, AppNotification, build, chronotype, notification, NotificationCard, build (+46 more)

### Community 8 - "Chronotype Client Models"
Cohesion: 0.03
Nodes (69): alarmOnFreeDays, alertness, asleep, chronotype, ChronotypeAssessment, ChronotypeAssessmentRequest, chronotypeSource, day (+61 more)

### Community 9 - "Sleep Client Models"
Cohesion: 0.03
Nodes (70): alertness, alertnessScore, asleep, averageSleepMinutes, Biorhythm, BiorhythmPoint, BiorhythmWindow, chiWHours (+62 more)

### Community 10 - "Brutal Buttons & Badges"
Cohesion: 0.03
Nodes (57): BrutalBadge, build, _color, _foregroundColor, icon, label, build, _color (+49 more)

### Community 11 - "Todo API & CP-SAT Imports"
Cohesion: 0.07
Nodes (23): _columns(), create_todo(), delete_todo(), get_todo(), _get_todo(), list_todos(), saved_todo(), todo_reads() (+15 more)

### Community 12 - "Quote Evaluation Script"
Cohesion: 0.07
Nodes (29): avoids_banned_phrases(), collect(), describe(), GeminiQuoter, has_ratings(), is_short(), main(), mentions_state() (+21 more)

### Community 13 - "Biorhythm Service"
Cohesion: 0.07
Nodes (23): hours(), User, RefreshTokenRepository, UserRepository, delete_account(), logout(), confirmed_logs(), debt_summary() (+15 more)

### Community 14 - "Project Docs: Rules, Sleep Model, README"
Cohesion: 0.05
Nodes (50): Gen Z Neo-brutalism UI style, Recolly project instructions (CLAUDE.md), Team ownership (Member 1 backend, Member 2 data/feature screens, Member 3 foundation/design), Planned tech stack (FastAPI, PostgreSQL, Flutter, CP-SAT, Vintern, PhoWhisper, Gemini, Kubernetes), Brutal* component library (BrutalCard, BrutalButton, BrutalIconButton, BrutalBadge, BrutalProgressBar, BrutalBottomNavBar), Figma to Flutter design system rules, Design tokens (AppColors, AppTypography, AppSpacing, AppRadii, AppBorders, AppShadows), Workflow for a Figma frame (get_design_context, map tokens, widget test) (+42 more)

### Community 15 - "Ollama Client & Reminder Tests"
Cohesion: 0.06
Nodes (17): OllamaClient, OllamaError, build_quote_prompt(), default_client(), llm_quote(), random_quote(), print_quote_for_each_persona(), run_demo() (+9 more)

### Community 16 - "Event API"
Cohesion: 0.07
Nodes (20): _check_occurrence(), check_todo(), checked_rrule(), create_event(), delete_event(), _edit_occurrence(), event_read(), get_event() (+12 more)

### Community 17 - "Health Profile API"
Cohesion: 0.08
Nodes (35): _assess(), assess_chronotype(), get_health_profile(), _mctq_result(), put_health_profile(), _r2(), _typical_week(), clock_from_hours() (+27 more)

### Community 18 - "Sleep Profile Page"
Cohesion: 0.04
Nodes (50): _alarmOnFreeDays, _animalTagline, _assess, _back, build, _buildFreeDays, _buildResult, _buildSchoolDays (+42 more)

### Community 19 - "DB Models & Enums"
Cohesion: 0.16
Nodes (17): Base, SystemTimeStamp, UUIDPrimaryKey, RefreshToken, CalendarConnection, CalendarDeletion, ConflictPolicy, ConflictResolution (+9 more)

### Community 20 - "Chronotype Estimation"
Cohesion: 0.08
Nodes (32): Animal, animal_from_mid_sleep(), Chronotype, estimate(), Night, sleep_debt(), sleep_need(), SleepDebt (+24 more)

### Community 21 - "Alertness Score Card"
Cohesion: 0.04
Nodes (49): AlertnessFailed, AlertnessLoading, AlertnessReady, AlertnessSnapshot, alertnessSnapshotOf, AlertnessUnavailable, at, build (+41 more)

### Community 22 - "Synthetic Timetable Generator"
Cohesion: 0.08
Nodes (16): build_table(), clock_range(), generate_injection_split(), generate_split(), main(), make_sessions(), make_zip(), slot_text() (+8 more)

### Community 23 - "Schedule API"
Cohesion: 0.09
Nodes (28): apply_schedule(), generate_schedule(), CalendarSettingsUpdate, CalendarStatus, SyncCheck, SyncResult, ErrorResponse, ORMModel (+20 more)

### Community 24 - "Schedule Client Models"
Cohesion: 0.04
Nodes (45): alertnessScore, bedBufferMinutes, blockMinutes, blocks, endAt, events, expiresAt, from (+37 more)

### Community 25 - "Voice Input Page"
Cohesion: 0.04
Nodes (43): apiErrorText, audio, audioSub, build, buttons, cancel, checkJob, clock (+35 more)

### Community 26 - "Day Energy Model"
Cohesion: 0.10
Nodes (24): day_energy(), DayEnergy, EnergyPoint, _mask(), _step_at(), _quantile(), alertness(), circadian() (+16 more)

### Community 27 - "Client Repositories"
Cohesion: 0.06
Nodes (37): ApiClient, _Mock, MockAuthRepository, MockHomeRepository, MockScheduleRepository, MockTodoRepository, MockUserRepository, MockVoiceRepository (+29 more)

### Community 28 - "Native Platform Runners"
Cohesion: 0.05
Nodes (20): audioplayers_darwin, AppDelegate, SceneDelegate, RunnerTests, RegisterGeneratedPlugins(), AppDelegate, MainFlutterWindow, RunnerTests (+12 more)

### Community 29 - "CP-SAT Scheduler"
Cohesion: 0.08
Nodes (12): Block, _ceil_slots(), check_range(), discard_suggestion(), focus_of(), generate(), get_suggestion(), _is_hard() (+4 more)

### Community 30 - "Sync Lab Script"
Cohesion: 0.07
Nodes (19): api(), at(), check(), clock(), cmd_check(), cmd_event(), cmd_google(), cmd_list() (+11 more)

### Community 31 - "Mascot & Custom Painters"
Cohesion: 0.05
Nodes (40): _InsetShadowPainter, StripesPainter, _CurvePainter, _NightsPainter, animal, AnimalMascot, _bearFur, build (+32 more)

### Community 32 - "MCTQ Questionnaire"
Cohesion: 0.10
Nodes (29): hours_after_midnight(), animal_from_msf_sc(), animal_from_rmeq(), assess(), ChronotypeAssessment, _duration(), MctqAnswers, MctqResult (+21 more)

### Community 33 - "Calendar Push Page"
Cohesion: 0.05
Nodes (41): bottomButtons, build, busy, CalendarPushPage, _CalendarPushPageState, chip, clashLines, createState (+33 more)

### Community 34 - "OCR Parsing & Prompt Guard"
Cohesion: 0.07
Nodes (13): OcrSubject, clean_text(), number_days(), text_day_schema(), clean_field(), parse_clock(), parse_day(), row_to_subject() (+5 more)

### Community 35 - "Calendar API"
Cohesion: 0.08
Nodes (13): check_calendar_sync(), connect_calendar(), disconnect_calendar(), get_calendar_status(), _status(), sync_calendar(), update_calendar_settings(), delete_me() (+5 more)

### Community 36 - "Google Sign-in & Sync Push"
Cohesion: 0.09
Nodes (14): sign_in(), _access_token(), api_error(), _delete_app_calendar(), _exdates(), _insert(), _push(), _push_event() (+6 more)

### Community 37 - "Theme Colors"
Cohesion: 0.05
Nodes (31): AppColors, chartBar, coral, cream, danger, deepSlate, disabled, green (+23 more)

### Community 38 - "Personal Page"
Cohesion: 0.05
Nodes (32): calendarStatus, healthProfile, isGoogleConnected, load, PersonalData, reminderSettings, user, build (+24 more)

### Community 39 - "Google OAuth Client"
Cohesion: 0.08
Nodes (13): GoogleAuthRevoked, GoogleError, GoogleGrant, GoogleUnavailable, _reason(), client_answering(), oauth_configured(), test_calendar_only_code_is_accepted_without_identity() (+5 more)

### Community 40 - "Theme Typography & Tokens"
Cohesion: 0.05
Nodes (33): AppBorders, AppRadii, AppShadows, AppSpacing, AppTheme, brutalBox, _build, _buttonStyle (+25 more)

### Community 41 - "Todo List Page"
Cohesion: 0.05
Nodes (38): askDelete, badge, build, buildBody, categoryName, _color, createState, dayMonth (+30 more)

### Community 42 - "Client DTO Models"
Cohesion: 0.05
Nodes (23): alertnessScore, asleep, date, fromJson, HomeOverview, kssCheckinDue, kssHi, kssLo (+15 more)

### Community 43 - "JWT Security & Config"
Cohesion: 0.10
Nodes (22): Config, _jwt_secret(), create_access_token(), decode_access_token(), decrypt(), encrypt(), _fernet(), hash_token() (+14 more)

### Community 44 - "Gemini OCR Eval"
Cohesion: 0.09
Nodes (19): finished_files(), is_synthetic(), run(), total_tokens(), load_photos(), client_answering(), completed(), test_failures_are_told_apart() (+11 more)

### Community 45 - "Notifications Data"
Cohesion: 0.05
Nodes (23): _byCategoryThenTime, category, chronotype, color, from, icon, label, load (+15 more)

### Community 46 - "Todo"
Cohesion: 0.05
Nodes (38): category, completedAt, copyWith, createdAt, deadlineAt, description, difficulty, dueAfter (+30 more)

### Community 47 - "Add Flow Test"
Cohesion: 0.07
Nodes (17): BrutalButton, main, pumpApp, pumpWidget, repositories, _buttonTravel, container, main (+9 more)

### Community 48 - "Edit Fields"
Cohesion: 0.05
Nodes (37): build, clearLabel, compact, controller, createState, dateLabel, _dateOnly, DateTimeField (+29 more)

### Community 49 - "Timetable Api"
Cohesion: 0.10
Nodes (19): create_subjects(), delete_subject(), _delete_subject(), _get_subject(), list_subjects(), update_subject(), user_tz(), OcrJobCreated (+11 more)

### Community 50 - "Test Ocr Api"
Cohesion: 0.08
Nodes (22): provider_from_env(), FakeVintern, ocr(), set(), poll(), test_a_flood_of_rows_is_capped_and_the_prompt_treats_input_as_data(), test_broken_rows_are_dropped(), test_failed_jobs_carry_a_contract_code() (+14 more)

### Community 51 - "Register Screen"
Cohesion: 0.06
Nodes (29): build, createState, dispose, _emailController, LoginCredentials, LoginScreen, _LoginScreenState, onForgotPassword (+21 more)

### Community 52 - "Api Client"
Cohesion: 0.06
Nodes (26): baseUri, close, _decode, delete, ext, guessContentType, patch, post (+18 more)

### Community 53 - "Google Smoke"
Cohesion: 0.09
Nodes (10): demo_user_token(), last_week_nights(), ok(), run_demo_flow(), check(), DualStackServer, expect(), get_auth_code() (+2 more)

### Community 54 - "Motivation Dialog"
Cohesion: 0.06
Nodes (26): of, repositories, RepositoryScope, updateShouldNotify, AppRepositories, assetPath, build, GoogleLogo (+18 more)

### Community 55 - "My Application"
Cohesion: 0.07
Nodes (14): fl_register_plugins(), main(), first_frame_cb(), my_application_activate(), my_application_class_init(), my_application_dispose(), my_application_init(), my_application_local_command_line() (+6 more)

### Community 56 - "Brutal Bottom Nav Bar"
Cohesion: 0.06
Nodes (25): _add, build, createState, _currentTab, NavigationPreviewPage, _NavigationPreviewPageState, _openedTabs, _pageFor (+17 more)

### Community 57 - "App Repositories"
Cohesion: 0.09
Nodes (15): api, auth, calendarSync, events, fromEnvironment, home, mock, reminders (+7 more)

### Community 58 - "Ocr Eval"
Cohesion: 0.12
Nodes (17): bootstrap_f1_difference(), difference(), bootstrap_f1_interval(), f1_of_counts(), f1_score(), injection_success_rate(), main(), match_rows() (+9 more)

### Community 59 - "Test Calendar Api"
Cohesion: 0.18
Nodes (28): check(), connect(), get_event(), push_only_sync(), settings(), sync(), test_a_new_link_writes_to_its_own_recolly_calendar(), test_an_edit_loaded_before_a_push_still_becomes_pending() (+20 more)

### Community 60 - "Barchat"
Cohesion: 0.06
Nodes (31): _band, build, _colorOf, _createSampleData, DailyEnergyChart, _dayTitle, drowsyWindows, endHour (+23 more)

### Community 61 - "Reminder Api"
Cohesion: 0.10
Nodes (11): get_random_quote(), get_reminder_settings(), put_reminder_settings(), register_device(), unregister_device(), DeviceRegister, Quote, ReminderSettings (+3 more)

### Community 62 - "Google Calendar Sheet"
Cohesion: 0.07
Nodes (27): body, build, busy, calendarScopes, connect, createState, didChangeDependencies, disconnect (+19 more)

### Community 63 - "Json Utils"
Cohesion: 0.06
Nodes (28): ClockTime, ClockWindow, compareTo, d, end, formatDate, formatDateOrNull, formatDateTime (+20 more)

### Community 64 - "Test Schedule Api"
Cohesion: 0.23
Nodes (24): add_todo(), at(), generate(), minutes(), overlaps(), parse(), prepare(), test_apply_a_subset_and_push_to_google() (+16 more)

### Community 65 - "Auth Gate"
Cohesion: 0.08
Nodes (18): AuthController, AuthGate, _AuthGateState, build, controller, createState, didChangeDependencies, dispose (+10 more)

### Community 66 - "Inset Text Field"
Cohesion: 0.07
Nodes (24): autofillHints, build, color, controller, cornerRadius, createState, errorText, helperText (+16 more)

### Community 67 - "Scan Result Page"
Cohesion: 0.07
Nodes (29): add, build, confirmReplace, createState, edit, groupIds, guessedSemester, _initialGroupIds (+21 more)

### Community 68 - "Voice Jobs"
Cohesion: 0.14
Nodes (11): claim_jobs(), give_up_old_jobs(), notify_voice_ready(), run_process_voice(), JobStatus, VoiceJob, create_job(), delete_expired() (+3 more)

### Community 69 - "Http Transport"
Cohesion: 0.08
Nodes (20): ApiException, ApiRequest, ApiResponse, body, _client, close, headers, HttpTransport (+12 more)

### Community 70 - "App Palette"
Cohesion: 0.07
Nodes (24): AppPalette, brightness, chartBar, coral, cream, danger, dark, deepSlate (+16 more)

### Community 71 - "Brutal Confirm Table"
Cohesion: 0.07
Nodes (24): build, label, onChanged, SettingsToggle, SettingsToggleCard, toggles, value, build (+16 more)

### Community 72 - "Edit Subject Sheet"
Cohesion: 0.07
Nodes (28): build, createState, dateText, day, dayName, dayNames, days, delete (+20 more)

### Community 73 - "Errors"
Cohesion: 0.08
Nodes (7): install_error_handlers(), caller_identity(), check_rate_limit(), upgrade_schema(), lifespan(), log_request(), read_root()

### Community 74 - "Kaggle Ollama"
Cohesion: 0.09
Nodes (12): keep_session_alive(), read_kaggle_secret(), send_chat_request(), server_answers(), start_asr_server(), start_ngrok_tunnel(), start_ollama_server(), start_tunnel() (+4 more)

### Community 75 - "Event Detail Page"
Cohesion: 0.07
Nodes (25): build, busy, canEdit, chooseScope, createState, delete, edit, editSubject (+17 more)

### Community 76 - "Sleep Log Form Page"
Cohesion: 0.07
Nodes (26): bed, build, createState, dispose, futureSkew, label, maxSleepHours, noteCtrl (+18 more)

### Community 77 - "Sleep Page"
Cohesion: 0.07
Nodes (20): build, _buildContent, createState, _data, _debtTipEarlierMinutes, _debtTipThresholdMinutes, didChangeDependencies, _isSavingReminder (+12 more)

### Community 78 - "Todo Form Page"
Cohesion: 0.07
Nodes (24): badge, build, category, createState, date, deadline, delete, description (+16 more)

### Community 79 - "Models Test"
Cohesion: 0.09
Nodes (14): main, repos, main, _mctqResultJson, _modelJson, _userJson, main, now (+6 more)

### Community 80 - "Api Exception"
Cohesion: 0.08
Nodes (18): code, fromResponse, isConflict, isForbidden, isNetworkError, isNotFound, isServiceUnavailable, isUnauthorized (+10 more)

### Community 81 - "Event"
Cohesion: 0.08
Nodes (25): allDay, Clash, clashes, createdAt, description, endAt, EventCreate, eventId (+17 more)

### Community 82 - "Timetable Import Page"
Cohesion: 0.08
Nodes (17): showAddScheduleSheet, openTodos, build, build, createState, openResult, picker, pickPhoto (+9 more)

### Community 83 - "Win32 Window"
Cohesion: 0.10
Nodes (9): Win32Window::Destroy(), Win32Window::GetClientArea(), Win32Window::Show(), EnableNonClientDpiScaling, Scale(), Win32Window::Win32Window(), WindowClassRegistrar, class_registered_ (+1 more)

### Community 84 - "Test Reminders"
Cohesion: 0.19
Nodes (12): run_send_reminders(), add_device(), add_todo(), deadline_in_days(), FakeSender, test_a_fixed_slot_or_study_block_is_announced_15_minutes_before(), test_a_second_run_in_the_same_window_sends_nothing(), test_dead_token_is_removed() (+4 more)

### Community 85 - "Voice Api"
Cohesion: 0.11
Nodes (7): get_voice_job(), job_result(), TodoDraftResponse, transcribe_audio(), TranscribeResponse, VoiceJobCreated, VoiceJobRead

### Community 86 - "Timeline"
Cohesion: 0.16
Nodes (5): Episode, Point, ProjectedNight, Timeline, required_wake()

### Community 87 - "Todo Parser"
Cohesion: 0.15
Nodes (11): build_calendar_table(), build_system_prompt(), describe_reference_time(), VoiceTodoParser, fake_ollama(), test_invalid_enum_values_fall_back(), test_light_mode_skips_repair_and_keeps_raw_transcript(), test_prompt_contains_calendar_and_category_rules() (+3 more)

### Community 88 - "Enums"
Cohesion: 0.08
Nodes (24): Chronotype, ChronotypeSource, ChronotypeSpectrum, DevicePlatform, EventKind, EventSource, fromJson, isFinished (+16 more)

### Community 89 - "Timetable"
Cohesion: 0.08
Nodes (24): code, color, confidence, createdAt, dayOfWeek, endDate, endTime, error (+16 more)

### Community 90 - "Test Db Session"
Cohesion: 0.11
Nodes (9): build_app(), fake_db(), RecordingSession, test_commit_happens_before_response_is_sent(), test_failed_request_rolls_back_and_never_commits(), request_lines(), test_bad_token_is_counted_by_ip(), test_client_error_is_logged_at_warning() (+1 more)

### Community 91 - "Redis Client"
Cohesion: 0.14
Nodes (5): MemoryStore, test_memory_store_increment_with_ttl(), test_set_get_delete(), test_value_expires_after_its_ttl(), test_memory_store_set_if_absent()

### Community 92 - "Sleep Data"
Cohesion: 0.08
Nodes (16): goalMinutes, hasSleepLogs, load, reminderSettings, SleepData, sleepDebt, tonight, withReminderSettings (+8 more)

### Community 93 - "Auth Controller"
Cohesion: 0.08
Nodes (20): AuthStatus, busy, clear, error, expireSession, getGoogleCode, googleScopes, isNewUser (+12 more)

### Community 94 - "Scan Page"
Cohesion: 0.09
Nodes (22): build, check, createState, didChangeDependencies, dispose, errorCode, errorText, failed (+14 more)

### Community 95 - "Calendar Autopush"
Cohesion: 0.12
Nodes (8): ApiError, run_calendar_maintenance(), _forget_after_rollback(), _push_after_commit(), push_now(), _submit_to_pool(), get_google_client(), test_daily_job_skips_a_revoked_user_and_keeps_going()

### Community 96 - "Conftest"
Cohesion: 0.14
Nodes (17): auth(), bearer(), client(), database(), days_from_now(), db(), google(), iso() (+9 more)

### Community 97 - "Time Parser"
Cohesion: 0.14
Nodes (10): longest_number_ending_at(), longest_number_starting_at(), parse_vietnamese_number(), to_24_hour(), VietnameseTimeParser, test_extract_deadline(), test_matched_phrases_explain_the_result(), test_parse_vietnamese_number() (+2 more)

### Community 98 - "Subject Form Page"
Cohesion: 0.09
Nodes (19): build, createState, days, dispose, end, firstDay, lastDay, nameCtrl (+11 more)

### Community 99 - "Event Edit Sheet"
Cohesion: 0.10
Nodes (19): CalendarEvent, build, createState, dispose, end, error, event, EventEditSheet (+11 more)

### Community 100 - "Auth Sheet Layout"
Cohesion: 0.09
Nodes (19): _AuthSheet, AuthSheetLayout, backgroundColor, build, children, foregroundColor, headline, sheetChildren (+11 more)

### Community 101 - "Today Timeline"
Cohesion: 0.09
Nodes (21): badge, build, color, entries, entry, _EntryPill, forDay, _foregroundColor (+13 more)

### Community 102 - "Batch Test"
Cohesion: 0.16
Nodes (8): kind_of(), main(), poll_job(), post_with_retry(), run_one(), summary_line(), test_kind_of_routes_by_extension(), test_summary_line_reports_failures()

### Community 103 - "User"
Cohesion: 0.17
Nodes (10): logout(), refresh_token(), sign_in_with_google(), is_valid_timezone(), AuthResponse, GoogleSignInRequest, RefreshRequest, TokenPair (+2 more)

### Community 104 - "Push"
Cohesion: 0.12
Nodes (5): FcmSender, get_push_sender(), is_invalid_token_error(), LogSender, test_fcm_sender_follows_the_v1_api()

### Community 105 - "Test Voice Api"
Cohesion: 0.18
Nodes (15): AsrUnavailable, FakeSender, post_audio(), run_worker(), test_client_filename_cannot_choose_the_path(), test_falls_back_to_rules_when_ollama_is_down(), test_kaggle_down_saves_the_recording_and_the_worker_finishes_it(), test_reference_time_without_offset_is_the_users_clock() (+7 more)

### Community 106 - "Transcriber"
Cohesion: 0.13
Nodes (7): AsrRejected, PhoWhisperTranscriber, make_transcriber(), test_errors_do_not_leak_the_tunnel_url(), test_missing_url_fails_early(), test_undecodable_audio_is_final(), test_uploads_raw_audio_with_token_and_returns_text()

### Community 107 - "Notifications Page"
Cohesion: 0.10
Nodes (18): build, _buildBody, categories, createState, _data, didChangeDependencies, _filter, _FilterBar (+10 more)

### Community 108 - "Calendar Sync"
Cohesion: 0.10
Nodes (19): calendarId, CalendarStatus, conflictCount, conflicts, connected, events, failed, fromJson (+11 more)

### Community 109 - "Reminder"
Cohesion: 0.10
Nodes (19): QuoteSource, author, bedtimeReminderEnabled, bedtimeReminderMinutesBefore, context, deadlineReminderEnabled, deadlineReminderHoursBefore, fromJson (+11 more)

### Community 110 - "Flutter Window"
Cohesion: 0.11
Nodes (6): FlutterWindow::OnDestroy(), FlutterWindow, flutter_controller_, FlutterWindow::FlutterWindow(), project_, Win32Window::OnDestroy()

### Community 111 - "Notebook Report"
Cohesion: 0.15
Nodes (7): build_report(), cell_text(), read_jsonl(), render_section(), summarize_rows(), test_empty_folder_says_so(), test_report_escapes_cells_and_summarizes()

### Community 112 - "Fake Transport"
Cohesion: 0.12
Nodes (12): ApiVoiceRepository, _client, getVoiceJob, transcribe, VoiceRepository, body, close, jsonResponse (+4 more)

### Community 113 - "App Typography"
Cohesion: 0.11
Nodes (13): AppTypography, body, button, caption, display, extraBold, fontFamily, label (+5 more)

### Community 114 - "Readme"
Cohesion: 0.15
Nodes (16): ApiClient (JSON, multipart, bearer token), ApiException, AppRepositories.fromEnvironment, AuthTokenStore, Flutter Data Layer (R06), DTOs with fromJson/toJson (snake_case wire), Mock repositories (mock/), OCR_NO_TABLE_FOUND mock error (+8 more)

### Community 115 - "Today Format"
Cohesion: 0.11
Nodes (17): AlertnessLevel, AlertnessTrend, clock, duration, goldenHint, greeting, hint, label (+9 more)

### Community 116 - "Sleep Page Test"
Cohesion: 0.11
Nodes (4): AlertnessScoreCard, _app, main, main

### Community 118 - "Calendar Sync 2"
Cohesion: 0.17
Nodes (16): Auto-push after commit, calendar-maintenance daily retry job, Google Calendar Sync (doc), G2 POST /calendar/sync, G6 connect Calendar, G8 calendar_id / sync settings, G9 POST /calendar/sync/check, Google busy time read (+8 more)

### Community 120 - "Animated Splash"
Cohesion: 0.12
Nodes (11): AnimatedSplash, _AnimatedSplashState, build, createState, dispose, duration, goNext, initState (+3 more)

### Community 121 - "Test Sleep Api"
Cohesion: 0.24
Nodes (12): add_log(), at(), put_profile(), test_biorhythm_typical_week(), test_biorhythm_with_sleep_logs(), test_profile_lifecycle(), test_sleep_debt(), test_sleep_log_crud_and_overlap() (+4 more)

### Community 122 - "Ocr Api"
Cohesion: 0.13
Nodes (4): get_ocr_job(), image_suffix(), upload_timetable_image(), delete_expired()

### Community 123 - "User 2"
Cohesion: 0.12
Nodes (15): Nullable, avatarUrl, createdAt, dateOfBirth, displayName, email, fromJson, googleCalendarConnected (+7 more)

### Community 124 - "Auth Controller Test"
Cohesion: 0.12
Nodes (9): controller, main, _newTokens, _savedTokens, storage, stored, transport, _user (+1 more)

### Community 125 - "Win32 Window 2"
Cohesion: 0.15
Nodes (9): FlutterWindow::OnCreate(), Win32Window::OnCreate(), Win32Window, child_content_, Point, x, y, quit_on_close_ (+1 more)

### Community 126 - "Api-V1"
Cohesion: 0.14
Nodes (15): API conventions (bearer auth, ISO 8601, RRULE, cursor pagination, PATCH semantics), Error format {detail, code}, FCM devices + push payload types (bedtime, deadline, event_start, voice_ready...), T1/T2 OCR timetable upload + job polling, recommended_sleep_at = min(natural_sleep_at, required_wake_at - sleep_need), Reminder settings (R1/R2), Timetable subjects T3-T6 (bulk save creates recurring events), V1/V2 voice transcribe + jobs (+7 more)

### Community 128 - "Sleep Repository"
Cohesion: 0.14
Nodes (13): MockSleepRepository, ApiSleepRepository, assessChronotype, _client, createSleepLog, deleteSleepLog, getBiorhythm, getHealthProfile (+5 more)

### Community 129 - "App Sounds"
Cohesion: 0.13
Nodes (9): AppSounds, enabled, fadeOutStart, _hooray, _mixContext, _play, playHooray, playStart (+1 more)

### Community 130 - "Confetti Burst"
Cohesion: 0.14
Nodes (12): blast, build, ConfettiBurst, _ConfettiBurstState, controller, createState, dispose, doneTimer (+4 more)

### Community 131 - "Cmakelists"
Cohesion: 0.19
Nodes (14): APPLICATION_ID com.recolly.app, APPLY_STANDARD_SETTINGS (Linux), BINARY_NAME client (Linux), Linux runner CMake project, flutter_assemble target (Linux), flutter INTERFACE library (libflutter_linux_gtk.so), Linux runner executable, APPLY_STANDARD_SETTINGS (Windows) (+6 more)

### Community 132 - "Pubspec"
Cohesion: 0.13
Nodes (15): dependencies, audioplayers, confetti, cupertino_icons, firebase_core, firebase_messaging, fl_chart, flutter (+7 more)

### Community 133 - "Docker-Compose"
Cohesion: 0.16
Nodes (15): build, command, container_name, depends_on, env_file, image, restart, condition (+7 more)

### Community 134 - "Api-V1 2"
Cohesion: 0.19
Nodes (14): clashes + rescheduled answer (auto-move CP-SAT blocks, list fixed clashes), Event object + E1-E5, Golden hours (peak_windows: lowest 25% predicted KSS), O1 GET /home (aggregated Home screen data), occurrence_start single-occurrence edit/delete (EXDATE exceptions), S1 POST /schedule/generate (CP-SAT suggested study blocks), Screen events -> HMM sleep inference (P1-P4, later), H7 GET /sleep-debt (debt + social jetlag) (+6 more)

### Community 135 - "Time Parser 3"
Cohesion: 0.18
Nodes (3): date_from_day_and_month(), date_from_weekday(), normalize_sentence()

### Community 136 - "Test Ocr Eval"
Cohesion: 0.26
Nodes (12): cell_recall(), false_positive_rate(), photo(), row(), test_bootstrap_difference_is_paired_on_common_photos(), test_bootstrap_resamples_whole_groups(), test_cell_recall_finds_names_and_rooms_in_markdown(), test_false_positive_rate_counts_only_non_timetable_photos() (+4 more)

### Community 137 - "Utils"
Cohesion: 0.18
Nodes (4): wWinMain(), CreateAndAttachConsole(), GetCommandLineArguments(), Utf8FromUtf16()

### Community 138 - "System Api"
Cohesion: 0.19
Nodes (3): health_check(), _redis_ok(), HealthStatus

### Community 139 - "Test Advice"
Cohesion: 0.24
Nodes (8): Advice, advice_for(), Source, test_every_animal_gets_its_own_advice_first_then_the_shared_advice(), test_every_line_has_text_and_a_source_link(), test_everyone_is_told_to_sleep_at_least_7_hours(), test_no_line_suggests_sleeping_less_than_7_hours(), test_only_wolves_get_the_night_owl_intervention()

### Community 140 - "Readme 2"
Cohesion: 0.22
Nodes (10): cloudflared tunnel service (webhook, Kaggle), Notes 22/11: log viewer, PhoWhisper on Kaggle, save recording first, Server request/business logs + Dozzle viewer, V2 GET /voice/jobs/{job_id}, Category rules layer (exam>assignment>study>personal>other), Recolly API server README, OCR_PROVIDER (gemini default | vintern), Task Success Rate (TSR) metric (+2 more)

### Community 141 - "Test Event Api"
Cohesion: 0.19
Nodes (11): event_body(), test_create_and_get(), test_create_validation(), test_delete_only_one_occurrence(), test_edit_only_one_occurrence(), test_event_of_a_connected_user_is_pending(), test_list_expands_recurring_events(), test_list_filters_and_range_errors() (+3 more)

### Community 142 - "Deps"
Cohesion: 0.19
Nodes (3): commit_when_endpoint_returns(), get_current_user(), get_db()

### Community 143 - "Brutal Press Feedback"
Cohesion: 0.15
Nodes (10): dispose, _fingerDown, isPressed, isPressEnabled, minimumPressedDuration, _minimumTimer, _press, pressAnimationDuration (+2 more)

### Community 144 - "Notifications Personal Test"
Cohesion: 0.15
Nodes (9): load, _loadAppFont, loader, main, _personalTab, pump, _pumpAt, pumpWidget (+1 more)

### Community 145 - "Test Voice Api 2"
Cohesion: 0.18
Nodes (4): TranscriptionResult, FakeTranscriber, speech(), set()

### Community 146 - "Main"
Cohesion: 0.17
Nodes (7): initializeApp, load, main, messaging, requestPermission, setUpPushForLocalTest, themeController

### Community 147 - "Auth"
Cohesion: 0.17
Nodes (10): accessToken, AuthSession, expiresIn, fromJson, isNewUser, refreshToken, toJson, tokens (+2 more)

### Community 148 - "Api-V1 3"
Cohesion: 0.18
Nodes (9): Google Calendar endpoints G1, G2, G6-G9, Google-only auth (A1-A3, serverAuthCode exchange, own JWTs), S2 POST /schedule/apply (save suggestions, 1h expiry), sync_mode off | push (two_way rejected), User object (U1-U3), calendar-maintenance daily retry of failed events, Background push sequence (save returns before Google push), Target calendar_id (primary; Recolly calendar needs calendar.app.created) (+1 more)

### Community 149 - "Reminders"
Cohesion: 0.23
Nodes (5): bedtime_reminders(), deadline_reminders(), due_reminders(), in_clock_window(), test_bedtime_reminder_comes_minutes_before_recommended_sleep()

### Community 150 - "Sleep Screens Layout Test"
Cohesion: 0.18
Nodes (7): main, pump, _pumpAt, pumpWidget, _screenSizes, _sleepTab, textScale

### Community 151 - "Calendar Sync Repository"
Cohesion: 0.20
Nodes (10): MockCalendarSyncRepository, ApiCalendarSyncRepository, CalendarSyncRepository, check, _client, connect, disconnect, getStatus (+2 more)

### Community 152 - "Event Repository"
Cohesion: 0.18
Nodes (9): MockEventRepository, ApiEventRepository, _client, createEvent, deleteEvent, EventRepository, getEvent, listEvents (+1 more)

### Community 153 - "Timetable Repository"
Cohesion: 0.20
Nodes (10): MockTimetableRepository, ApiTimetableRepository, _client, deleteSubject, getOcrJob, listSubjects, saveSubjects, TimetableRepository (+2 more)

### Community 154 - "Pubspec 2"
Cohesion: 0.18
Nodes (11): flutter_launcher_icons, adaptive_icon_background, adaptive_icon_foreground, android, background_color_ios, image_path, ios, macos (+3 more)

### Community 155 - "Manifest"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 156 - "Docker-Compose 2"
Cohesion: 0.24
Nodes (11): healthcheck, interval, retries, test, timeout, container_name, healthcheck, image (+3 more)

### Community 159 - "Reminder Repository"
Cohesion: 0.22
Nodes (9): MockReminderRepository, ApiReminderRepository, _client, getSettings, randomQuote, registerDevice, ReminderRepository, saveSettings (+1 more)

### Community 161 - "Send Reminders"
Cohesion: 0.22
Nodes (3): floor_to_period(), reminder_claim_key(), test_floor_to_period_rounds_down_to_the_mark()

### Community 162 - "Docker-Compose 3"
Cohesion: 0.20
Nodes (9): container_name, image, ports, restart, volumes, services, logs, volumes (+1 more)

### Community 163 - "Api-V1 4"
Cohesion: 0.22
Nodes (10): Bayesian posterior over (phi, chi_w) personalisation, H8 GET /biorhythm (Process S/C, predicted KSS, projected sleep), B1/B2 biorhythm model params + reset (later), C1 POST /chronotype/assess (MCTQ/rMEQ -> lion/bear/wolf + dolphin flag), Health profile object (H1/H2), Alertness A = H+(t) - H(t); KSS = 7.5 - 9A; alertness_score, KSS check-ins (K1-K3, Bayes update, later), MCTQ MSFsc chronotype scoring (+2 more)

### Community 164 - "Voice-Pipeline"
Cohesion: 0.24
Nodes (8): R5 GET /quotes/random (Ollama LLM with fallback), Kaggle GPU via Cloudflare tunnels (PhoWhisper-medium + Ollama qwen2.5:14b), Measured latency (LLM slowest; 5-26s total), transcriber.py PhoWhisperTranscriber, draft_from_rules_only fallback (parser = rules), time_parser.py VietnameseTimeParser (rule-based deadline), voice_jobs.py (create_job, process_job), todo_parser.py VoiceTodoParser (LLM repair, title, category, priority)

### Community 165 - "Ocr-Pipeline"
Cohesion: 0.24
Nodes (6): Gemini reader (gemini-3.5-flash-lite, JSON output), scripts/generate_timetables.py synthetic timetable generator, Prompt-injection guard (service/llm/guard.py), OCR evaluation (R12): synthetic dev/test sets, ocr_eval, gemini_ocr_eval, kaggle notebook, OCR_PROVIDER readers (service/ocr/readers.py: read_raw + parse), Vintern -> markdown -> Ollama reader (removed from Kaggle)

### Community 166 - "Test Calendar Api 2"
Cohesion: 0.20
Nodes (7): connected(), insert_while_the_user_edits(), insert_while_the_user_deletes(), insert_while_the_user_deletes_one(), test_connect_errors(), test_disconnect_deletes_only_the_calendar_the_app_created(), test_reconnect_with_calendar_only_code()

### Community 167 - "Flutter Native Splash"
Cohesion: 0.22
Nodes (8): color, icon_background_color, image, flutter_native_splash, android_12, color, color_android, fullscreen

### Community 168 - "Docker-Compose 4"
Cohesion: 0.22
Nodes (9): container_name, environment, image, ports, restart, POSTGRES_DB, POSTGRES_PASSWORD, POSTGRES_USER (+1 more)

### Community 169 - "Api-V1 5"
Cohesion: 0.25
Nodes (9): X1 GET /health (db + redis liveness), openapi.yaml (OpenAPI 3.1 source of truth), Recolly API v1 (Draft 4), Shared enums (chronotype, sync_status, job_status, event_kind...), server/docs/calendar_sync.md (server sync design), server/docs/sync_test_cases.md manual checklist, Google Calendar: team guide, OCR pipeline: timetable photo -> subjects (+1 more)

### Community 170 - "Scheduler"
Cohesion: 0.28
Nodes (8): KSS = 7.5 - 9a (team assumption), CP-SAT golden hours and focus level (doc), Todo focus level from difficulty (DEFAULT_DIFFICULTY by category), Golden/low/normal windows (Timeline.windows, KSS percentiles), Objective cost = TIER_COST[focus][tier] + KSS*100 + start_slot//4, Schmidt, Collette, Cajochen & Peigneux 2007 A time to think, Category labelling rules for todos, ortools==9.15.6755

### Community 171 - "Plan 2026-11-14"
Cohesion: 0.28
Nodes (8): PR #25 blocked_windows + max_hard_blocks_per_day, B1 deadline_buffer_minutes, B2 blocked_windows (BlockedWindow with weekdays), B3 max_hard_blocks_per_day (HARD_LIMIT_REACHED), Backlog A3-A5 (rate limit, webhook dedupe, transcript cache), B4-B7 constraints, Google OR-Tools CP-SAT docs, Plan 14/11: Redis + scheduler constraints, KeyValueStore / RedisStore / MemoryStore (app/core/redis_client.py)

### Community 172 - "Todo 2"
Cohesion: 0.22
Nodes (9): Recording script: 60 test sentences, Sentence tags (time_only, relative_date, no_deadline, code_switch, domain_term), 3-speaker split s01/s02/s03 by id mod 3, 95% CI p +/- 1.96 sqrt(p(1-p)/n), Experiment TODO: should we fine-tune PhoWhisper?, Failure taxonomy (asr_command, asr_domain, asr_time, parser_date, parser_other), Paired bootstrap on delta TSR, WER = (S+D+I)/N via DP (+1 more)

### Community 173 - "Requirements"
Cohesion: 0.22
Nodes (9): cryptography==50.0.2, server requirements-dev.txt, pillow==13.0.0, pytest==9.2.0, server requirements.txt, fastapi[standard]==0.146.0, httpx==0.28.1, pyjwt==2.15.1 (+1 more)

### Community 174 - "Test Todo Api"
Cohesion: 0.36
Nodes (7): create(), test_create_validation(), test_create_with_defaults(), test_list_sorts_filters_and_pages(), test_scheduled_minutes_and_delete_keeps_study_events(), test_status_drives_completed_at(), titles()

### Community 175 - "Pubspec 3"
Cohesion: 0.25
Nodes (8): flutter, assets, fonts, uses-material-design, asset, family, fonts, weight

### Community 176 - "Auth Screens Test"
Cohesion: 0.25
Nodes (3): main, _pumpOnPhone, pumpWidget

### Community 178 - "Docker-Compose 5"
Cohesion: 0.54
Nodes (8): environment, POSTGRES_DATABASE_URL, REDIS_URL, VOICE_AUDIO_DIR, environment, environment, environment, environment

### Community 179 - "Docker-Compose 6"
Cohesion: 0.25
Nodes (8): build, container_name, env_file, image, ports, restart, volumes, server

### Community 180 - "Docker-Compose 7"
Cohesion: 0.25
Nodes (8): voice-worker, build, command, container_name, env_file, image, restart, volumes

### Community 181 - "Notes 2026-11-19"
Cohesion: 0.32
Nodes (7): Akerstedt, Folkard & Portin 2004 Aviat Space Environ Med, Notes 19/11: 5 backend PRs + sleep model science check, Ingre et al. 2014 PLoS ONE, Process U post-lunch dip (validated extension), PR #26 Redis suggestion store, PR #27 R39 send_reminders job with FCM HTTP v1, redis==8.1.0

### Community 182 - "Test Timetable Api"
Cohesion: 0.46
Nodes (6): class_events(), create(), test_delete_and_replace(), test_editing_a_subject_moves_its_event(), test_subject_becomes_a_weekly_class_event(), test_subject_validation()

### Community 184 - "Pubspec 4"
Cohesion: 0.29
Nodes (6): description, environment, sdk, name, publish_to, version

### Community 185 - "Docker-Compose 8"
Cohesion: 0.29
Nodes (7): build, command, container_name, env_file, image, restart, reminders

### Community 186 - "Todo Parser 2"
Cohesion: 0.33
Nodes (4): TodoDraft, build_result(), test_ollama_draft_with_rule_deadline(), fake_parse()

### Community 188 - "Analysis Options"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 189 - "Api Config"
Cohesion: 0.33
Nodes (5): _, ApiConfig, baseUrl, googleServerClientId, useMock

### Community 190 - "Docker-Compose 9"
Cohesion: 0.33
Nodes (6): tunnel, command, container_name, depends_on, image, profiles

### Community 191 - "Docker-Compose 10"
Cohesion: 0.33
Nodes (6): x-app, build, depends_on, env_file, image, restart

### Community 193 - "Notes 2026-11-18"
Cohesion: 0.33
Nodes (5): Commit before response fix (commit_when_endpoint_returns), Notes 17-18/11: real Google Calendar + quota cooldown, Google 429 returned as 503 without retry, scripts/google_smoke.py real-Google smoke test, PR #23 Google 429 exponential retry (1,2,4s)

### Community 194 - "Notes 2026-11-19 2"
Cohesion: 0.33
Nodes (5): Jewett et al. 1999 J Sleep Res, Mongrain et al. 2006 J Sleep Res, Skeldon & Dijk 2025 npj Biological Timing and Sleep, Tassi & Muzet 2000 Sleep Med Rev, Watson et al. 2015 sleep duration recommendation

### Community 196 - "Pubspec 5"
Cohesion: 0.40
Nodes (5): dev_dependencies, flutter_launcher_icons, flutter_lints, flutter_test, sdk

### Community 197 - "Pubspec 6"
Cohesion: 0.40
Nodes (5): web, background_color, generate, image_path, theme_color

### Community 198 - "Week Calendar Page"
Cohesion: 0.50
Nodes (4): blocksOfDay, CalendarBlock, WeekCalendarPage, _WeekCalendarPageState

### Community 199 - "Pubspec 7"
Cohesion: 0.50
Nodes (4): windows, generate, icon_size, image_path

### Community 200 - "Index"
Cohesion: 0.50
Nodes (3): flutter_bootstrap.js loader, Web splash screen style (#9CC5C5), Flutter web index.html

### Community 201 - "Win32 Window 4"
Cohesion: 0.50
Nodes (3): Size, height, width

## Ambiguous Edges - Review These
- `System architecture (Flutter app, FastAPI /api/v1, PostgreSQL, Redis, Kaggle, FCM, Gemini)` → `Planned tech stack (FastAPI, PostgreSQL, Flutter, CP-SAT, Vintern, PhoWhisper, Gemini, Kubernetes)`  [AMBIGUOUS]
  .claude/CLAUDE.md · relation: conceptually_related_to

## Knowledge Gaps
- **1962 isolated node(s):** `repositories`, `themeController`, `createState`, `initState`, `dispose` (+1957 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 3182 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **58 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `User` connect `Biorhythm Service` to `Sleep & Biorhythm API`, `Calendar Sync & Schedule Guard`, `Gemini OCR & LLM Clients`, `Todo API & CP-SAT Imports`, `Deps`, `Event API`, `Health Profile API`, `DB Models & Enums`, `Reminders`, `CP-SAT Scheduler`, `Sync Lab Script`, `Send Reminders`, `Calendar API`, `Google Sign-in & Sync Push`, `JWT Security & Config`, `Timetable Api`, `Google Smoke`, `Test Calendar Api`, `Voice Jobs`, `Test Reminders`, `Calendar Autopush`, `Conftest`?**
  _High betweenness centrality (0.009) - this node is a cross-community bridge._
- **Are the 72 inferred relationships involving `User` (e.g. with `_status()` and `_check_occurrence()`) actually correct?**
  _`User` has 72 INFERRED edges - model-reasoned connections that need verification._
- **What connects `repositories`, `themeController`, `createState` to the rest of the system?**
  _1962 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Week Calendar Page` be split into smaller, more focused modules?**
  _Cohesion score 0.02 - nodes in this community are weakly interconnected._
- **Why does `ClockTime` connect `Json Utils` to `Chronotype Client Models`, `Sleep Client Models`, `Edit Subject Sheet`, `Sleep Profile Page`, `Timetable`?**
  _High betweenness centrality (0.008) - this node is a cross-community bridge._
- **Are the 43 inferred relationships involving `Event` (e.g. with `_check_occurrence()` and `event_read()`) actually correct?**
  _`Event` has 43 INFERRED edges - model-reasoned connections that need verification._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `System architecture (Flutter app, FastAPI /api/v1, PostgreSQL, Redis, Kaggle, FCM, Gemini)` and `Planned tech stack (FastAPI, PostgreSQL, Flutter, CP-SAT, Vintern, PhoWhisper, Gemini, Kubernetes)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._