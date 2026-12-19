<div align="center"><a name="readme-top"></a>

# GitHub Actions Workflows for Multi-Platform App Development

![GitHub](https://img.shields.io/badge/github-%23121011.svg?style=for-the-badge&logo=github&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/github%20actions-%232671E5.svg?style=for-the-badge&logo=githubactions&logoColor=white)
![Github Pages](https://img.shields.io/badge/github%20pages-121013?style=for-the-badge&logo=github&logoColor=white)
![Kotlin](https://img.shields.io/badge/kotlin-%237F52FF.svg?style=for-the-badge&logo=kotlin&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

&copy; 2026 [Mifos Initiative](https://github.com/openMF)

</div>

---

## The reusable workflow set

> **Developer source of truth: [`DEVELOPMENT.md`](DEVELOPMENT.md)** — the topology, who owns what,
> the **"where does my change go?" router**, and the ordered change procedure. `CLAUDE.md` /
> `AGENTS.md` point AI agents at it. Read it before changing anything here or in a child repo.

These reusable workflows form a **3-tier repository chain** — this orchestrator fans out to dedicated
per-platform publish ladders, all under `openMF`:

```
Consumer (kmp-project-template + forks)        Tier 1 — thin wrapper
    └─ uses openMF/mifos-x-actionhub/.github/workflows/<name>.yaml@v1.0.X →
openMF/mifos-x-actionhub  (THIS REPO)          Tier 2 — orchestrator
    └─ uses openMF/mifos-x-actionhub-publish-*-kmp@v2.0.X →
openMF/mifos-x-actionhub-publish-{android,     Tier 3 — per-platform build / sign / publish ladders
                    apple,desktop,web}-kmp
```

**Orchestrator workflows** (`.github/workflows/`):

- **Uniform promotion ladder** across Android / iOS / macOS / Desktop / Web (internal → beta → production) — `release-multi-platform.yaml` + per-platform `release-{android,apple,desktop,web}.yaml`
- **Approval gates** via GHA `environment:` protection rules (consumer-configured)
- **Supersede semantics** (`concurrency.cancel-in-progress: true`) — a new release cancels pending approvals
- **Scheduled calendar tags** — `tag-weekly-release.yaml`, `tag-monthly-release.yaml`
- **PR validation + ops** — `pr-check.yaml`, `rollback.yaml`, `security-scan.yaml`, `deployment-status.yaml`, `release-notes-generate.yaml`, `quality-gate.yaml`

**Tier-3 per-platform repositories** — the actual build/sign/publish logic, pinned per-workflow at `@v2.0.X` (desktop `@v3.0.X`):

- [`mifos-x-actionhub-publish-android-kmp`](https://github.com/openMF/mifos-x-actionhub-publish-android-kmp)
- [`mifos-x-actionhub-publish-apple-kmp`](https://github.com/openMF/mifos-x-actionhub-publish-apple-kmp) — iOS + macOS
- [`mifos-x-actionhub-publish-desktop-kmp`](https://github.com/openMF/mifos-x-actionhub-publish-desktop-kmp)
- [`mifos-x-actionhub-publish-web-kmp`](https://github.com/openMF/mifos-x-actionhub-publish-web-kmp)

> **History (v1.0.83):** these workflows were once a `-v2` opt-in surface beside a separate v1 set.
> As of **v1.0.83** the `-v2` suffix is dropped — they are now the **single canonical set** — and the
> old v1 workflows were removed. Consumers pinned to old tags keep working; bump to `v1.0.83+` using
> the un-suffixed names. ⚠️ **The detailed per-workflow reference sections further down document the
> RETIRED v1 surface and are kept for historical reference only** — for the current set, see
> `DEVELOPMENT.md`.

📖 [`DEVELOPMENT.md`](DEVELOPMENT.md) — developer SoT + change router · [`.github/V2_GUIDE.md`](./.github/V2_GUIDE.md) — canonical secret schema · [`CONTRIBUTING.md`](./CONTRIBUTING.md) — which repo owns which change · [`PLATFORM_REGISTRY.yaml`](./PLATFORM_REGISTRY.yaml) — the per-platform repo registry.

---

<details>
<summary><kbd>Table of contents</kbd></summary>

#### TOC

- [The reusable workflow set](#the-reusable-workflow-set) — tiers, workflows, publish ladders
- [Kotlin Multiplatform Project Setup Guide](#kotlin-multiplatform-project-setup-guide) — generic KMP + Fastlane setup
- [Runner images](#runner-images)

> Full developer guide (topology, ownership, change router): [`DEVELOPMENT.md`](DEVELOPMENT.md).

####

</details>

## Kotlin Multiplatform Project Setup Guide

### Supported Platforms

- Android
- iOS
- Desktop (Windows, macOS, Linux)
- Web (Kotlin/JS, wasmJS)

### Recommended Project Structure

```
project-root/
│
├── buildLogic/            # Shared build configuration
├── gradle/                # Gradle wrapper and configuration
│
├── core/                  # Core business logic module
│   ├── common/            # Common code shared across platforms
│   ├── model/             # Model classes and data structures
│   ├── data/              # Data models and repositories
│   ├── network/           # Networking and API clients
│   ├── domain/            # Domain-specific logic
│   ├── ui/                # UI components and screens
│   ├── designsystem/      # App-wide design system
│   └── datastore/         # Local data storage
│
├── feature/               # Feature Specific module
│   ├── feature-a/         # Feature-specific logic
│   ├── feature-b/         # Feature-specific logic
│   └── feature-c/         # Feature-specific logic
│
├── androidApp/            # Android-specific implementation
├── iosApp/                # iOS-specific implementation
├── desktopApp/            # Desktop application module
├── webApp/                # Web application module
│
├── shared/                # Shared Kotlin Multiplatform code
│   ├── src/
│   │   ├── commonMain/    # Shared business logic
│   │   ├── androidMain/   # Android-specific code
│   │   ├── iosMain/       # iOS-specific code
│   │   ├── desktopMain/   # Desktop-specific code
│   │   ├── jsMain/        # Web-specific code
│       └── wasmJsMain/    # Web-specific code
│
├── Fastfile              # Fastlane configuration
├── Gemfile               # Ruby dependencies
└── fastlane/             # Fastlane configurations
```

### Development Environment

- JDK 17 or higher
- Kotlin 1.9.x
- Gradle 8.x
- Android Studio Hedgehog or later
- Xcode 15+ (for iOS development)
- Node.js 18+ (for web development)

### Required Github Secrets

In order to automate the build and deployment process, you need to configure the following secrets
in your GitHub repository settings:

| Platform          | Key Name                                     | Description                                                                  | Encoding/Format | Required |
|-------------------|----------------------------------------------|------------------------------------------------------------------------------|-----------------|----------|
| Android           | `ORIGINAL_KEYSTORE_FILE`                     | Base64 encoded release keystore                                              | Base64          | Yes      |
| Android           | `ORIGINAL_KEYSTORE_FILE_PASSWORD`            | Keystore password                                                            | String          | Yes      |
| Android           | `ORIGINAL_KEYSTORE_ALIAS`                    | Keystore alias                                                               | String          | Yes      |
| Android           | `ORIGINAL_KEYSTORE_ALIAS_PASSWORD`           | Keystore alias password                                                      | String          | Yes      |
|                   |                                              |                                                                              |                 |          |
| Android           | `UPLOAD_KEYSTORE_FILE`                       | Base64 encoded release keystore for upload                                   | Base64          | Yes      |
| Android           | `UPLOAD_KEYSTORE_FILE_PASSWORD`              | Upload keystore password                                                     | String          | Yes      |
| Android           | `UPLOAD_KEYSTORE_ALIAS`                      | Upload keystore alias                                                        | String          | Yes      |
| Android           | `UPLOAD_KEYSTORE_ALIAS_PASSWORD`             | Upload keystore alias password                                               | String          | Yes      |
|                   |                                              |                                                                              |                 |          |
| Google Services   | `GOOGLESERVICES`                             | Google Services JSON content                                                 | Base64          | Yes      |
| Play Console      | `PLAYSTORECREDS`                             | Play Store service account credentials                                       | Base64          | Yes      |
| Firebase          | `FIREBASECREDS`                              | Firebase App Distribution credentials                                        | Base64          | Yes      |
|                   |                                              |                                                                              |                 |          |
| iOS               | `NOTARIZATION_APPLE_ID`                      | Apple ID for app notarization                                                | String          | Yes      |
| iOS               | `NOTARIZATION_PASSWORD`                      | Password for notarization process                                            | String          | Yes      |
| iOS               | `NOTARIZATION_TEAM_ID`                       | Apple Developer Team ID                                                      | String          | Yes      |
| iOS               | `APPSTORE_KEY_ID`                            | App Store Connect API key ID                                                 | String          | Yes      |
| iOS               | `APPSTORE_ISSUER_ID`                         | App Store Connect issuer ID                                                  | String          | Yes      |
| iOS               | `APPSTORE_AUTH_KEY`                          | Base64-encoded App Store Connect API key content                             | String          | Yes      |
| iOS               | `MATCH_SSH_PRIVATE_KEY`                      | Base64-encoded SSH private key for Match repository access                   | String          | Yes      |
| iOS               | `MATCH_PASSWORD`                             | Password to decrypt the provisioning profiles and certificates used by Match | String          | Yes      |
|                   |                                              |                                                                              |                 |          |
| macOS             | `KEYCHAIN_PASSWORD`                          | Password for the temporary signing keychain                                  | String          | Yes      |
| macOS             | `CERTIFICATES_PASSWORD`                      | Password used to import signing certificates into the keychain               | String          | Yes      |
| macOS             | `MAC_APP_DISTRIBUTION_CERTIFICATE_B64`       | Base64-encoded macOS App Distribution certificate (.p12)                     | String          | Yes      |
| macOS             | `MAC_INSTALLER_DISTRIBUTION_CERTIFICATE_B64` | Base64-encoded macOS Installer Distribution certificate (.p12)               | String          | Yes      |
| macOS             | `MAC_EMBEDDED_PROVISION_B64`                 | Base64-encoded embedded provisioning profile (.provisionprofile)             | String          | Yes      |
| macOS             | `MAC_RUNTIME_PROVISION_B64`                  | Base64-encoded runtime provisioning profile (.provisionprofile)              | String          | Yes      |
|                   |                                              |                                                                              |                 |          |
| Desktop (Windows) | `WINDOWS_SIGNING_KEY`                        | Signing key for Windows application                                          | String          | No       |
| Desktop (Windows) | `WINDOWS_SIGNING_PASSWORD`                   | Password for Windows signing key                                             | String          | No       |
| Desktop (Windows) | `WINDOWS_SIGNING_CERTIFICATE`                | Certificate for Windows app signing                                          | String          | No       |
|                   |                                              |                                                                              |                 |          |
| Desktop (MacOS)   | `MACOS_SIGNING_KEY`                          | Signing key for MacOS application                                            | String          | No       |
| Desktop (MacOS)   | `MACOS_SIGNING_PASSWORD`                     | Password for MacOS signing key                                               | String          | No       |
| Desktop (MacOS)   | `MACOS_SIGNING_CERTIFICATE`                  | Certificate for MacOS app signing                                            | String          | No       |
|                   |                                              |                                                                              |                 |          |
| Desktop (Linux)   | `LINUX_SIGNING_KEY`                          | Signing key for Linux application                                            | String          | No       |
| Desktop (Linux)   | `LINUX_SIGNING_PASSWORD`                     | Password for Linux signing key                                               | String          | No       |
| Desktop (Linux)   | `LINUX_SIGNING_CERTIFICATE`                  | Certificate for Linux app signing                                            | String          | No       |

### Fastlane Setup

#### Install Fastlane

```bash
# Install Ruby (if not already installed)
brew install ruby

# Install Fastlane
gem install fastlane

# Create Gemfile
bundle init

# Add Fastlane to Gemfile
bundle add fastlane
```

#### Fastfile Configuration

`Fastfile`:

```ruby
default_platform(:android)

platform :android do
  desc "Assemble debug APKs."
  lane :assembleDebugApks do |options|
    gradle(
      tasks: ["assembleDebug"],
    )
  end

  desc "Assemble Release APK"
  lane :assembleReleaseApks do |options|
    options[:storeFile] ||= "release_keystore.keystore"
    options[:storePassword] ||= "Mifospay"
    options[:keyAlias] ||= "key0"
    options[:keyPassword] ||= "Mifos@123"

    # Generate version
    generateVersion = generateVersion()

    buildAndSignApp(
      taskName: "assemble",
      buildType: "Release",
      storeFile: options[:storeFile],
      storePassword: options[:storePassword],
      keyAlias: options[:keyAlias],
      keyPassword: options[:keyPassword],
    )
  end

  desc "Bundle Play Store release"
  lane :bundlePlayStoreRelease do |options|
    options[:storeFile] ||= "release_keystore.keystore"
    options[:storePassword] ||= "Mifospay"
    options[:keyAlias] ||= "key0"
    options[:keyPassword] ||= "Mifos@123"

    # Generate version
    generateVersion = generateVersion()

    # Generate Release Note
    releaseNotes = generateReleaseNotes(
      repoName: "mobile-wallet-testing",
    )

    # Write the generated release notes to default.txt
    buildConfigPath = "metadata/android/en-GB/changelogs/default.txt"
    File.write(buildConfigPath, releaseNotes)

    buildAndSignApp(
      taskName: "bundle",
      buildType: "Release",
      storeFile: options[:storeFile],
      storePassword: options[:storePassword],
      keyAlias: options[:keyAlias],
      keyPassword: options[:keyPassword],
    )
  end

  desc "Publish Release Play Store artifacts to Firebase App Distribution"
  lane :deploy_on_firebase do |options|
    options[:apkFile] ||= "mifospay-android/build/outputs/apk/prod/release/mifospay-android-prod-release.apk"
    options[:serviceCredsFile] ||= "secrets/firebaseAppDistributionServiceCredentialsFile.json"
    options[:groups] ||= "mifos-wallet-testers"

    # Generate Release Note
    releaseNotes = generateReleaseNotes(
      repoName: "mobile-wallet-testing",
    )

    firebase_app_distribution(
      app: "1:64530857057:android:f8d67b786db1b844",
      android_artifact_type: "APK",
      android_artifact_path: options[:apkFile],
      service_credentials_file: options[:serviceCredsFile],
      groups: options[:groups],
      release_notes: "#{releaseNotes}",
    )
  end

  desc "Deploy internal tracks to Google Play"
  lane :deploy_internal do |options|
    options[:aabFile] ||= "mifospay-android/build/outputs/bundle/prodRelease/mifospay-android-prod-release.aab"
    upload_to_play_store(
      track: 'internal',
      aab: options[:aabFile],
      skip_upload_metadata: true,
      skip_upload_images: true,
      skip_upload_screenshots: true,
    )
  end

  desc "Promote internal tracks to beta on Google Play"
  lane :promote_to_beta do
    upload_to_play_store(
      track: 'internal',
      track_promote_to: 'beta',
      skip_upload_changelogs: true,
      skip_upload_metadata: true,
      skip_upload_images: true,
      skip_upload_screenshots: true,
    )
  end

  desc "Promote beta tracks to production on Google Play"
  lane :promote_to_production do
    upload_to_play_store(
      track: 'beta',
      track_promote_to: 'production',
      skip_upload_changelogs: true,
      skip_upload_metadata: true,
      skip_upload_images: true,
      skip_upload_screenshots: true,
    )
  end

  desc "Generate artifacts for the given [build] signed with the provided [keystore] and credentials."
  private_lane :buildAndSignApp do |options|
    # Get the project root directory
    project_dir = File.expand_path('..', Dir.pwd)

    # Construct the absolute path to the keystore
    keystore_path = File.join(project_dir, 'keystores', options[:storeFile])

    # Check if keystore exists
    unless File.exist?(keystore_path)
      UI.error "Keystore file not found at: #{keystore_path}"
      UI.error "Please ensure the keystore file exists at the correct location"
      exit 1 # Exit with error code 1
    end

    gradle(
      task: options[:taskName],
      build_type: options[:buildType],
      properties: {
        "android.injected.signing.store.file" => keystore_path,
        "android.injected.signing.store.password" => options[:storePassword],
        "android.injected.signing.key.alias" => options[:keyAlias],
        "android.injected.signing.key.password" => options[:keyPassword],
      },
      print_command: false,
    )
  end

  desc "Generate Version"
  lane :generateVersion do
    # Generate version file
    gradle(tasks: ["versionFile"])

    # Set version from file
    ENV['VERSION'] = File.read("../version.txt").strip

    # Calculate and set version code
    commit_count = `git rev-list --count HEAD`.to_i
    tag_count = `git tag | grep -v beta | wc -l`.to_i
    ENV['VERSION_CODE'] = ((commit_count + tag_count) << 1).to_s

    UI.success("Set VERSION=#{ENV['VERSION']} VERSION_CODE=#{ENV['VERSION_CODE']}")
  end

  desc "Generate release notes"
  lane :generateReleaseNotes do |options|
    branchName = `git rev-parse --abbrev-ref HEAD`.chomp()
    releaseNotes = changelog_from_git_commits(
      commits_count: 1,
    )
    releaseNotes
  end

end

platform :ios do

  #############################
  # Shared Private Lane Helpers
  #############################

  private_lane :setup_ci_if_needed do
    unless ENV['CI']
      UI.message("🖥️ Running locally, skipping CI-specific setup.")
    else
      setup_ci
    end
  end

  private_lane :load_api_key do |options|
    app_store_connect_api_key(
      key_id: options[:appstore_key_id] || "HA469T6757",
      issuer_id: options[:appstore_issuer_id] || "8er9e361-9603-4c3e-b147-be3b1o816099",
      key_filepath: options[:key_filepath] || "./secrets/Auth_Key.p8",
      duration: 1200
    )
  end

  private_lane :fetch_certificates_with_match do |options|
    match(
      type: options[:match_type] || "adhoc",
      app_identifier: options[:app_identifier] || "com.example.9af3c1d2",
      readonly: true,
      git_url: options[:git_url] || "git@github.com:openMF/ios-provisioning-profile.git",
      git_branch: options[:git_branch] || "master",
      git_private_key: options[:git_private_key] || "./secrets/match_ci_key",
      force_for_new_devices: true,
      api_key: Actions.lane_context[SharedValues::APP_STORE_CONNECT_API_KEY]
    )
  end

  private_lane :build_ios_project do |options|
    app_identifier = options[:app_identifier] || "com.example.9af3c1d2"
    provisioning_profile_name = options[:provisioning_profile_name] || "match AdHoc com.example.9af3c1d2"

    cocoapods(
      podfile: "cmp-ios/Podfile",
      clean_install: true,
      repo_update: true
    )

    update_code_signing_settings(
      use_automatic_signing: false,
      path: "cmp-ios/iosApp.xcodeproj",
      targets: "iosApp",
      team_id: "G432R4FZP6",
      code_sign_identity: "Apple Distribution",
      profile_name: provisioning_profile_name,
      bundle_identifier: "com.example.9af3c1d2"
    )

    build_ios_app(
      scheme: "iosApp",
      workspace: cmp - ios / iosApp.xcworkspace,
      output_name: "iosApp.ipa",
      output_directory: "cmp-ios/build",
      skip_codesigning: "Release"
    )
  end

  ###################
  # Main Public lanes
  ###################

  desc "Build Ios application"
  lane :build_ios do |options|
    options[:scheme] ||= "iosApp"
    options[:project_path] ||= "cmp-ios/iosApp.xcodeproj"
    options[:output_name] ||= "iosApp.ipa"
    options[:output_directory] ||= "cmp-ios/build"

    cocoapods(
      podfile: "cmp-ios/Podfile",
      clean_install: true,
      repo_update: true
    )

    build_ios_app(
      scheme: options[:scheme],
      project: options[:project_path],
      output_name: options[:output_name],
      output_directory: options[:output_directory],
      skip_codesigning: true,
      skip_archive: true
    )
  end

  desc "Build Signed Ios application"
  lane :build_signed_ios do |options|
    setup_ci_if_needed
    load_api_key(options)
    fetch_certificates_with_match(options)
    build_ios_project(options)
  end

  desc "Increment build number from latest Firebase release"
  lane :increment_version do |options|
    service_file = options[:serviceCredsFile] || "./secrets/firebaseAppDistributionServiceCredentialsFile.json"

    latest_release = firebase_app_distribution_get_latest_release(
      app: options[:firebase_app_id] || "1:728434912738:ios:1d81f8e53ca7a6f31a1dbb",
      service_credentials_file: service_file
    )

    if latest_release
      increment_build_number(
        xcodeproj: "cmp-ios/iosApp.xcodeproj",
        build_number: latest_release[:buildVersion].to_i + 1
      )
    else
      UI.important("⚠️ No existing Firebase release found. Skipping build number increment.")
    end
  end

  desc "Generate release notes"
  lane :generateReleaseNote do
    branchName = `git rev-parse --abbrev-ref HEAD`.chomp()
    releaseNotes = changelog_from_git_commits(
      commits_count: 1,
    )
    releaseNotes
  end

  desc "Upload iOS application to Firebase App Distribution"
  lane :deploy_on_firebase do |options|
    service_file = options[:serviceCredsFile] || "./secrets/firebaseAppDistributionServiceCredentialsFile.json"
    groups = options[:groups] || "mifos-mobile-testers"
    firebase_app_id = options[:firebase_app_id] ||= "1:728434912738:ios:1d81f8e53ca7a6f31a1dbb"

    increment_version(serviceCredsFile: service_file)

    build_signed_ios(
      options.merge(
        match_type: "adhoc",
        provisioning_profile_name: "match AdHoc com.example.9af3c1d2"
      )
    )

    releaseNotes = generateReleaseNote()

    firebase_app_distribution(
      app: firebase_app_id,
      service_credentials_file: service_file, ,
      release_notes: releaseNotes,
      groups: groups
    )
  end

  desc "Upload beta build to TestFlight"
  lane :beta do |options|

    setup_ci_if_needed
    load_api_key(options)
    fetch_certificates_with_match(
      options.merge(match_type: "appstore")
    )

    increment_version_number(
      xcodeproj: "cmp-ios/iosApp.xcodeproj",
      version_number: "1.0.0"
    )

    latest_build_number = latest_testflight_build_number(
      app_identifier: options[:app_identifier] || "com.example.9af3c1d2",
      api_key: Actions.lane_context[SharedValues::APP_STORE_CONNECT_API_KEY]
    )

    increment_build_number(
      xcodeproj: "cmp-ios/iosApp.xcodeproj",
      build_number: latest_build_number + 1
    )

    build_ios_project(
      options.merge(
        provisioning_profile_name: "match AppStore com.example.9af3c1d2"
      )
    )

    pilot(
      api_key: Actions.lane_context[SharedValues::APP_STORE_CONNECT_API_KEY],
      skip_waiting_for_build_processing: true
    )
  end

  desc "Upload iOS Application to AppStore"
  lane :release do |options|

    setup_ci_if_needed
    load_api_key(options)
    fetch_certificates_with_match(
      options.merge(match_type: "appstore")
    )

    increment_version_number(
      xcodeproj: "cmp-ios/iosApp.xcodeproj",
      version_number: "1.0.0"
    )

    latest_build_number = latest_testflight_build_number(
      app_identifier: options[:app_identifier] || "com.example.9af3c1d2",
      api_key: Actions.lane_context[SharedValues::APP_STORE_CONNECT_API_KEY]
    )

    increment_build_number(
      xcodeproj: "cmp-ios/iosApp.xcodeproj",
      build_number: latest_build_number + 1
    )

    update_plist(
      plist_path: "cmp-ios/iosApp/Info.plist",
      block: proc do |plist|
        plist['NSContactsUsageDescription'] = 'This app requires access to your contacts to enable autofill and collaboration features.'
        plist['NSLocationWhenInUseUsageDescription'] = 'This app does not use your location to suggest services near you.'
        plist['NSBluetoothAlwaysUsageDescription'] = 'This app does not use Bluetooth to communicate with nearby devices.'
      end
    )

    build_ios_project(
      options.merge(
        provisioning_profile_name: "match AppStore com.example.9af3c1d2"
      )
    )

    deliver(
      screenshots_path: "./fastlane/screenshots_ios",
      metadata_path: options[:metadata_path] || "./fastlane/metadata",
      submit_for_review: true,
      automatic_release: true,
      api_key: Actions.lane_context[SharedValues::APP_STORE_CONNECT_API_KEY],
      skip_app_version_update: true,
      force: true,
      precheck_include_in_app_purchases: false,
      overwrite_screenshots: true,
      app_rating_config_path: options[:app_rating_config_path] || "./fastlane/age_rating.json",
      submission_information: {
        add_id_info_uses_idfa: false,
        add_id_info_limits_tracking: false,
        add_id_info_serves_ads: false,
        add_id_info_tracks_action: false,
        add_id_info_tracks_install: false,
        content_rights_has_rights: true,
        content_rights_contains_third_party_content: false,
        export_compliance_platform: 'ios',
        export_compliance_compliance_required: false,
        export_compliance_encryption_updated: false,
        export_compliance_app_type: nil,
        export_compliance_uses_encryption: false,
        export_compliance_is_exempt: true,
        export_compliance_contains_third_party_cryptography: false,
        export_compliance_contains_proprietary_cryptography: false,
        export_compliance_available_on_french_store: true
      }
    )
  end
end
```

### Code Quality Checks

- Static code analysis (Detekt)
- Code formatting (Spotless)
- Dependency guard
- Unit and UI testing

### Release Management

- Semantic versioning
- Automated beta deployments
- Cross-platform release automation

### Resources

- [Kotlin Multiplatform Documentation](https://kotlinlang.org/docs/multiplatform.html)
- [Compose Multiplatform Guide](https://www.jetbrains.com/lp/compose-multiplatform/)
- [Fastlane Documentation](https://docs.fastlane.tools/)

<div align="right">

[![Back To Top](https://img.shields.io/badge/Back%20To%20Top-Blue?style=flat)](#readme-top)

</div>

---

## Runner images

Runner labels are written in the workflows themselves — there are no `CI_RUNNER_*` variables to set:

- **Linux:** `ubuntu-latest`, which follows GitHub's newest Ubuntu image by itself.
- **Windows:** `windows-latest`, likewise.
- **macOS:** pinned per job (`macos-15` for the build and release jobs, `macos-26` / `macos-latest` where a job needs
  Xcode 26), because a new macOS image is also a new Xcode toolchain. To move a job to a new image, change its label
  and run one PR check on it first.

A caller can still choose its own runners through the explicit inputs (e.g. `runner_pool_mac: '["self-hosted","macOS"]'`).
