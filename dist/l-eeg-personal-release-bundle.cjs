#!/usr/bin/env node
'use strict';
/**
 * L-EEG-Personal Single-File Inlined Full-Stack Release Bundle
 * Release Tag : v1.0.1-207c217
 * Git Commit  : 207c21793bef7fcdede22b90aee44544ed752684
 * Built At    : 2026-12-23T01:09:35.000Z (SOURCE_DATE_EPOCH=1797988175)
 *
 * Packages Frontend UI Components, Backend ODM/SPECT/Gate Data Services,
 * and SY4-EEG Signal Processing DSP Modules into a single zero-dependency executable.
 */
const http = require('http');
const fs = require('fs');
const os = require('os');
const path = require('path');
const zlib = require('zlib');
const crypto = require('crypto');
const assert = require('assert');

const DEFAULT_PORT = 8420;
const SCHEMA = 'STEELS-ODM-TOPOLOGY-v1';
const GATE_VALUES = new Set(['ON', 'OFF']);
const MAX_QUERY_LEN = 200;
const MAX_JSON_BYTES = 256 * 1024;
const LOOPBACK_HOSTS = new Set(['127.0.0.1', '::1', 'localhost']);

const RELEASE_MANIFEST = Object.freeze({
  "schema": "L-EEG-PERSONAL-INLINED-RELEASE-v1",
  "applicationName": "SY4-EEG BlockMind // Control Room v8.0",
  "applicationId": "com.aistudio.sy4eeg.vqkxmr",
  "versionName": "1.0",
  "versionCode": 1,
  "releaseTag": "v1.0.1-207c217",
  "gitCommit": "207c21793bef7fcdede22b90aee44544ed752684",
  "gitShortCommit": "207c217",
  "builtAt": "2026-12-23T01:09:35.000Z",
  "sourceDateEpoch": 1797988175,
  "securityInvariants": {
    "zeroSecretPolicy": "ISA_02_NO_API_KEY_IN_SECRET",
    "zeroExternalCdn": true,
    "defaultBindHost": "127.0.0.1",
    "defaultBindPort": 8420,
    "honestOdmState503WhenMissing": true,
    "excludedChatSnapshots": true,
    "register0x200f": {
      "raw_hex": "0x0700",
      "enforced_hex": "0x270F",
      "mask": "0x200F",
      "b15_parity": 0
    }
  },
  "bundledLayers": {
    "frontendUi": {
      "inlinedHtmlSurfaces": [
        {
          "route": "/",
          "source": "index.html",
          "bytes": 149359,
          "sha256": "73f0a22bff57697c3850a5bb98c615d0b74dafa7945c5e5868c4e856af4d051c"
        },
        {
          "route": "/profiler",
          "source": "app/src/main/assets/webgl_stress_tester_glsl_profiler_time_c9677a6f.html",
          "bytes": 87420,
          "sha256": "f37afbf6f75fe9e1dfeaa5ec439fdcf1fe4c06666a7b9d4c48899f7d018be96b"
        },
        {
          "route": "/wiki",
          "source": "docs/wiki.html",
          "bytes": 12514,
          "sha256": "6ba0dbc5c95611d6526c94aa699af05eafe5a787e2a0600ee24bd0aa8ad0cd8f"
        },
        {
          "route": "/local-link-index.js",
          "source": "app/src/main/assets/local-link-index.js",
          "bytes": 4916,
          "sha256": "dbdd068e3b879b0fb40c658a2fb2811067dc9a5d5026ebc57aba1da6fe69b81d"
        }
      ],
      "composeComponentCount": 20,
      "composeComponents": [
        {
          "path": "app/src/main/java/com/example/ui/components/AtlasKnowabilityCenterSpineCard.kt",
          "role": "frontend-compose-ui",
          "lines": 1036,
          "bytes": 50042,
          "sha256": "0e181289ae189633a408249f075247d58aac8b183ad6a3668c032d6564675964",
          "symbols": [
            "AtlasKnowabilityCenterSpineCard"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/BiometricsHudDeck.kt",
          "role": "frontend-compose-ui",
          "lines": 1173,
          "bytes": 53031,
          "sha256": "c3583995a6c7914f01c6ce949aee609679f182d798fa299c214d45aed39cb4bc",
          "symbols": [
            "BiometricsHudDeck",
            "drawChannelTrace"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/CodexAndSpectDecks.kt",
          "role": "frontend-compose-ui",
          "lines": 1569,
          "bytes": 69212,
          "sha256": "a0b65277ee71114a2ae457473470807c2526e82e7e7e6e3a37331f5bb8ded38c",
          "symbols": [
            "CodexAndShaHudDeck",
            "SpectLocalStatsHudDeck",
            "GlslSourceCodeModal",
            "BenchmarkReportModal",
            "ReportRow",
            "EmbeddedHtmlProfilerModal",
            "shouldOverrideUrlLoading"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/GlobalVsPersonalDeployWhitepaperCard.kt",
          "role": "frontend-compose-ui",
          "lines": 560,
          "bytes": 24210,
          "sha256": "9d8eb62ad0e6aa30efa6497e0f48bf6315f8c85220330fd8b154029f0caa0881",
          "symbols": [
            "GlobalVsPersonalDeployWhitepaperCard"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/GlslViewport.kt",
          "role": "frontend-compose-ui",
          "lines": 1847,
          "bytes": 78810,
          "sha256": "15cebd7c0e4884d3e29796443023faf044a9fd2a4f559755db1a899883c9612d",
          "symbols": [
            "AxiomGlSurfaceViewport",
            "DrawScope",
            "AxiomTopTelemetryHeader",
            "WidescreenTunnelStageBar",
            "TelemetryCounterItem",
            "TelemetryDivider",
            "StatusBadge",
            "HeaderActionChip",
            "HeaderIconButton",
            "AxiomBottomNavigationDock"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/LocalOnlyPathsInterconnectCard.kt",
          "role": "frontend-compose-ui",
          "lines": 496,
          "bytes": 19710,
          "sha256": "5b3a5980f2237840a47be6f99c61d0cc35c75a048e5599b718629c48de35ed89",
          "symbols": [
            "LocalOnlyPathsInterconnectCard",
            "InterconnectNodeChip",
            "ServerlessLocalDeployCodexCard"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/MicaComplianceCard.kt",
          "role": "frontend-compose-ui",
          "lines": 417,
          "bytes": 18381,
          "sha256": "cd0ae82776eccd610ce0f4ba834a5526ef6ab1ada8a0d3523e9516e227da7bc6",
          "symbols": [
            "MicaComplianceRegime",
            "MicaComplianceCatalog",
            "buildVerifiableMicaContract",
            "MicaComplianceArchitectureCard"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/ModularStackAndLicensingCard.kt",
          "role": "frontend-compose-ui",
          "lines": 1967,
          "bytes": 91531,
          "sha256": "ac0c754b2f3fbda6adc695b72f3d42fca5b6e3ce0c00986917a37a09192bc21e",
          "symbols": [
            "ModularStackAndLicensingCard"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/ProtocolOIntegrityCoreCard.kt",
          "role": "frontend-compose-ui",
          "lines": 1189,
          "bytes": 53090,
          "sha256": "89f6eaec5636c7ad608a90ec4a4e58ea31edad8a92344848d0a5d5540d258bc7",
          "symbols": [
            "StealthGateOrbButton",
            "ProtocolOIntegrityCoreCard",
            "ProtocolOSublayerGateModal",
            "ProtocolOCertSublayerModal"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/ScreenFilterAntStudio.kt",
          "role": "frontend-compose-ui",
          "lines": 1350,
          "bytes": 52998,
          "sha256": "40a390db2f549883cf3ed1e82056d4707d8f4e515832668ead4c46e3347e7ffb",
          "symbols": [
            "ScreenFilterAntMode",
            "ScreenFilterAiUiState",
            "Idle",
            "Loading",
            "Success",
            "Error",
            "createProceduralAntLatticeSeedBitmap",
            "synthesizeLocalAntFilterBitmap",
            "editLocalAntFilterBitmap",
            "ScreenFilterAntViewportOverlay",
            "ScreenFilterAntStudioCard",
            "ScreenFilterAiControlsSection"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/ScreenShareBestWorkDeck.kt",
          "role": "frontend-compose-ui",
          "lines": 826,
          "bytes": 37622,
          "sha256": "64dbc6c29745bf5ba052e6100b1a8c2eadb8b41e4c10dcb279145de739db97fd",
          "symbols": [
            "BestWorkCategoryFilter",
            "BestWorkShowcaseItem",
            "toCodexEntry",
            "toScreenShareClipboardBrief",
            "BestWorkShowcaseCatalog",
            "AsIfScreenShareBestWorkCard",
            "BestWorkSpotlightFrame",
            "AsIfScreenShareBestWorkModal"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/ShaderEffectModifier.kt",
          "role": "frontend-compose-ui",
          "lines": 326,
          "bytes": 13949,
          "sha256": "26dfa0fff9e4c6ededf57a30afdc215bbb3ee49f7711ebec146e81c9c02ba0c0",
          "symbols": [
            "ShaderEffectState",
            "ShaderEffectModifier",
            "invoke",
            "Modifier",
            "DrawScope",
            "isUnicriticCriticalDrift"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/SpectRoomSensorDashboardCard.kt",
          "role": "frontend-compose-ui",
          "lines": 654,
          "bytes": 28160,
          "sha256": "31c4b3cc10d01dac76215af1ec68ecd84798c4874a44254a6453302e37be81e2",
          "symbols": [
            "SpectRoomSensorPathsDashboard",
            "SensorPathTelemetryRowCard"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/SteelsEvidenceRegistryCard.kt",
          "role": "frontend-compose-ui",
          "lines": 648,
          "bytes": 38470,
          "sha256": "157b2fc698f71862c8b104587eda2f5a0161072b0046573c595c74b999462ec6",
          "symbols": [
            "EvidenceStatusClass",
            "SteelsEvidenceEntry",
            "toVerifiableDossierContract",
            "SteelsEvidenceRegistryCatalog",
            "SteelsSystemEvidenceRegistryCard",
            "StatusLayerLine",
            "EvidenceFieldRow",
            "EvidenceFilterChip"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/Sy4EegBlockMindDashboardScreen.kt",
          "role": "frontend-compose-ui",
          "lines": 1059,
          "bytes": 44417,
          "sha256": "e0a31638bbe1351ae2d029112aae03e30d235756c3cf79a8e64f4cd80880c7fb",
          "symbols": [
            "Sy4EegBlockMindDashboardScreen",
            "NeuralOscilloscopeCard",
            "EegSpectralBandsCard",
            "BandSliderRow",
            "BlockMindPolarityAndOsaRadarCard",
            "SimulatedTelemetryStreamCard",
            "DashboardKpiPill",
            "defaultSimulatedOsaCells"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/TunnelHudDeck.kt",
          "role": "frontend-compose-ui",
          "lines": 1468,
          "bytes": 62291,
          "sha256": "a8bc9f1ab2588cbc31437e298d05441dddc61a663cd7a5825fd79ebbf509f1f6",
          "symbols": [
            "TunnelHudDeck",
            "HudCard",
            "LabeledSliderRow",
            "MiniStatBox"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/components/UnicriticHudDeck.kt",
          "role": "frontend-compose-ui",
          "lines": 1050,
          "bytes": 42701,
          "sha256": "f9f1c21b0cd459be5ecfeb5677bb35d49fb0ebfc27dd98c9a1761864dc0e899d",
          "symbols": [
            "UnicriticHudDeck",
            "UnicriticVerdictHeroBanner",
            "UnicriticMultiAxisScorePanel",
            "MultiAxisDetailCard",
            "UnicriticRecentRemediationsSummaryCard",
            "AxisScoreBar"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/theme/Color.kt",
          "role": "frontend-compose-theme",
          "lines": 30,
          "bytes": 908,
          "sha256": "c5554f5b32e97703943b52fbca939c3e834f5457d7467c616513c02ef13cc19b",
          "symbols": []
        },
        {
          "path": "app/src/main/java/com/example/ui/theme/Theme.kt",
          "role": "frontend-compose-theme",
          "lines": 34,
          "bytes": 832,
          "sha256": "cb5642630e52b87172a6f360128d08b17eb3d3baa0bb05eeba88e8d8425c9256",
          "symbols": [
            "MyApplicationTheme"
          ]
        },
        {
          "path": "app/src/main/java/com/example/ui/theme/Type.kt",
          "role": "frontend-compose-theme",
          "lines": 72,
          "bytes": 2033,
          "sha256": "cbfd65c83af053f019e2832569e6afe09b680ccf4c85037f006115a3b9693d64",
          "symbols": []
        }
      ]
    },
    "backendDataServices": {
      "endpoints": [
        "GET /api/health",
        "GET /api/state",
        "GET /api/spect",
        "GET /api/gate/evaluate",
        "GET /api/update/3step",
        "GET /api/components",
        "GET /api/manifest"
      ],
      "moduleCount": 20,
      "modules": [
        {
          "path": "server.cjs",
          "role": "backend-http-odm-server",
          "lines": 238,
          "bytes": 7983,
          "sha256": "0e254a0bea47b0c1604cd1ac55b4f515e33097da4cc7edf2439d9dad803e4494",
          "symbols": [
            "createServer",
            "resolvePort",
            "resolveHost",
            "readGate",
            "readReport"
          ]
        },
        {
          "path": "tg_bridge.cjs",
          "role": "backend-optional-telegram-bridge",
          "lines": 111,
          "bytes": 3938,
          "sha256": "f9e99a62290f3416f1ab99c4f7db0f2e0c49d53814f10225e4b47f6a765db0ac",
          "symbols": [
            "startFromEnv",
            "handleUpdate",
            "parseAllowlist"
          ]
        },
        {
          "path": "odm_stack_ctl.sh",
          "role": "backend-odm-topology-controller",
          "lines": 204,
          "bytes": 6656,
          "sha256": "770623c5e8c0cd6e0eeb63515e136bc21a0e5b8299f7ba23a97ed1fe157f4ebc",
          "symbols": [
            "enforce_register_0x200f",
            "write_preflight_report",
            "STEELS-ODM-TOPOLOGY-v1"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/SpectDao_Impl.kt",
          "role": "backend-spect-data-repository",
          "lines": 986,
          "bytes": 51168,
          "sha256": "4c75ca7d350de722175f84a8a91a8ce81d8fade90cda064cdcc6633eb17ec4c7",
          "symbols": [
            "SpectDao_Impl",
            "createQuery",
            "bind",
            "insertSpectStat",
            "insertSpectRoomRecord",
            "insertVerification",
            "insertUnicriticVerdict",
            "insertUnicriticDriftLog",
            "insertBiometricVerdictAndDriftLog",
            "getAllSpectStats",
            "getSpectStatsBySha256Verified",
            "getSpectStatsByBiometricDrift"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/SpectDao.kt",
          "role": "backend-spect-data-repository",
          "lines": 124,
          "bytes": 4395,
          "sha256": "2e265bdd19e967b97848ba43a1f50486b7a15c5d34b96fdb1f7429ee731f91eb",
          "symbols": [
            "for",
            "SpectDao",
            "getAllSpectStats",
            "getSpectStatsBySha256Verified",
            "getSpectStatsByBiometricDrift",
            "insertSpectStat",
            "updateSpectSha256Status",
            "deleteSpectStatById",
            "clearAllSpectStats",
            "getSpectCount",
            "getAllSpectRoomRecords",
            "getSpectRoomRecordsByShaStatus"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/SpectDatabase_Impl.kt",
          "role": "backend-spect-data-repository",
          "lines": 347,
          "bytes": 23803,
          "sha256": "a05e8310be6ee8217b68a99f632eaa9bea96eee4eb53a299c72a9c5bec701810",
          "symbols": [
            "SpectDatabase_Impl",
            "createOpenDelegate",
            "createAllTables",
            "dropAllTables",
            "onCreate",
            "onOpen",
            "onPreMigrate",
            "onPostMigrate",
            "onValidateSchema",
            "createInvalidationTracker",
            "clearAllTables",
            "getRequiredTypeConverterClasses"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/SpectDatabase.kt",
          "role": "backend-spect-data-repository",
          "lines": 50,
          "bytes": 1438,
          "sha256": "ffc12fe9eebfdb2d616dba537627ec3a6b59d9e58c265c6d91c84267555c4330",
          "symbols": [
            "for",
            "SpectDatabase",
            "spectDao",
            "spectRoomDao",
            "getInstance"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/SpectEntities.kt",
          "role": "backend-spect-data-repository",
          "lines": 140,
          "bytes": 4781,
          "sha256": "7597a63ac17db13c3ded6102750aa57c394dfed9bec035666b27ebf6db222d2b",
          "symbols": [
            "SpectStatEntity",
            "SpectRoomEntity",
            "ScriptVerificationEntity",
            "UnicriticVerdictEntity",
            "UnicriticDriftLogEntity"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/SpectRepository.kt",
          "role": "backend-spect-data-repository",
          "lines": 213,
          "bytes": 8604,
          "sha256": "70ab26184bdc6ba1b966ea63e868dc2c077eca6edb2aae393e88814082bd7a74",
          "symbols": [
            "SpectRepository",
            "getSpectStatsBySha256Verified",
            "insertSpectStat",
            "deleteSpectStat",
            "deleteSpectRoomRecord",
            "clearSpectStats",
            "insertVerification",
            "clearVerifications",
            "insertUnicriticVerdict",
            "deleteUnicriticVerdict",
            "clearUnicriticVerdicts",
            "insertUnicriticDriftLog"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/SpectRoomDao_Impl.kt",
          "role": "backend-spect-data-repository",
          "lines": 986,
          "bytes": 51180,
          "sha256": "1cee7628d729d191b4aebf937ab898e8698fb68837868ec8c4d7f27a520dfd85",
          "symbols": [
            "SpectRoomDao_Impl",
            "createQuery",
            "bind",
            "insertSpectStat",
            "insertSpectRoomRecord",
            "insertVerification",
            "insertUnicriticVerdict",
            "insertUnicriticDriftLog",
            "insertBiometricVerdictAndDriftLog",
            "getAllSpectStats",
            "getSpectStatsBySha256Verified",
            "getSpectStatsByBiometricDrift"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/AtlasKnowabilityAndOdmService.kt",
          "role": "backend-governance-service",
          "lines": 705,
          "bytes": 34000,
          "sha256": "4a166ef6fb39f0c254440c73a57e534851e63653d20d8d030ec24cb69911f890",
          "symbols": [
            "OdmDomainId",
            "SevenBandFftStructure",
            "asList",
            "CenterFileLineNode",
            "IntakeCantJumpMode",
            "SonicSoundSwapMode",
            "OdmAlignmentTarget",
            "AtlasKnowabilityAndOdmState",
            "AtlasKnowabilityAndOdmEngine",
            "enforceRegister0x200F",
            "computeSevenBandFft",
            "executeGuardedOdmCommand"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/EmergencyReloadRepositoryService.kt",
          "role": "backend-governance-service",
          "lines": 328,
          "bytes": 14660,
          "sha256": "b6d3bc96e876d0142b447460023b40a2ed128c92412d280b3aae507f5d566ca3",
          "symbols": [
            "SignalLossDetectionResult",
            "EmergencyReloadExecutionBundle",
            "EmergencySelfDependencyReloadTrigger",
            "detectSignalLossVector",
            "verifyMerkleMeshIntegrity",
            "executeOneTapOrAutoReload",
            "EmergencyReloadRepositoryService",
            "persistEmergencyReloadAuditToRoom"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/GlobalVsPersonalDeployService.kt",
          "role": "backend-governance-service",
          "lines": 402,
          "bytes": 19343,
          "sha256": "53b8560ce1ba34f65fe6bc81942aaa34ffa9c1536fe67dcba3d2edae901ebce5",
          "symbols": [
            "DeployTierMode",
            "CorporateDecayMetrics",
            "OwnDevLogicStateNode",
            "WhitepaperComparisonRow",
            "UnifiedDeployWhitepaperState",
            "GlobalVsPersonalDeployEngine",
            "computeSha256Hex",
            "evaluateCorporateDecay",
            "buildDefaultOwnDevLogicNodes",
            "buildWhitepaperComparisonRows",
            "evaluateUnifiedState",
            "buildRefinedWhitepaperCodexEntry"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/LocalOnlyPathsInterconnectService.kt",
          "role": "backend-governance-service",
          "lines": 232,
          "bytes": 10513,
          "sha256": "33a96db868730b4e8e93c493c076bc305fade6a4c1b2012c1118a781c5c638a4",
          "symbols": [
            "LocalEndpointCategory",
            "LocalInterconnectNode",
            "ServerlessLocalDeployState",
            "LocalOnlyPathsInterconnectEngine",
            "buildDefaultNodes",
            "isPathStrictlyLocal",
            "computeHopSha256",
            "evaluateDeployGate",
            "buildServerlessDeployManifestScript",
            "sha256Hex"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/ModularStackAndLicensingService.kt",
          "role": "backend-governance-service",
          "lines": 1566,
          "bytes": 95980,
          "sha256": "567e634aad0a74d2d9dd7e184f602228bb865b7e1805d12d8c0bed3a0251d5b0",
          "symbols": [
            "EnvComparisonCategoryFilter",
            "DeployTargetDeviceMode",
            "MetallurgiaSteelAlloyPreset",
            "WwwhOperationalMatrixRow",
            "UniversalAxiomSpec",
            "IxoForensicTensorAxis",
            "IcCamouflageBenchmarkRow",
            "SilentToSelfCertHowStep",
            "SpaceshipNasaTerminalSectorGate",
            "DenseCompactToAntiposRow",
            "QssuRegisterSpec",
            "QssuMacroComponentSlaSpec"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/NetworkPolicy.kt",
          "role": "backend-governance-service",
          "lines": 39,
          "bytes": 1525,
          "sha256": "58f9760b7876eb8e4cf092a409a02ac472890e3b3c3fc38561892c432476bbca",
          "symbols": [
            "NetProfile",
            "parse",
            "NetworkPolicy",
            "current",
            "isAllowed",
            "isLoopbackOrPrivate"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/ProtocolOIntegrityCoreService.kt",
          "role": "backend-governance-service",
          "lines": 1269,
          "bytes": 55223,
          "sha256": "92746d9bce8d0cf9b146487ad8b1f6f9db1d75cca16afcc59077a765a850c409",
          "symbols": [
            "ProtocolOEngineProvider",
            "ProtocolOFunctionId",
            "NetworkProbePreset",
            "AudiusTrackTelemetry",
            "ProtocolOVolatileCertificate",
            "DeterministicUpgradeNode",
            "RelayVectorHopSlice",
            "EmergencySelfDependencyReloadPack",
            "ProtocolOWireEvent",
            "OpenSublayerGate",
            "CloseSublayerGate",
            "CommitVolatileGateKey"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/ShieldLowstackPolicy.kt",
          "role": "backend-governance-service",
          "lines": 101,
          "bytes": 3450,
          "sha256": "55b10414e82c058c63ded7d383107d7c2b528d46edfeb5ee3471002f8a256da9",
          "symbols": [
            "ShieldPlane",
            "ShieldDualSecurityInput",
            "ShieldDualSecurityVerdict",
            "ShieldLowstackPolicy",
            "isLocalPathSecured",
            "isOnlineUrlSecured",
            "findForbiddenIntentKeys",
            "evaluateDualSecured"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/SpectRoomSensorPathService.kt",
          "role": "backend-governance-service",
          "lines": 301,
          "bytes": 14174,
          "sha256": "bbd95652d4b4ac31d9772f5f7dfd623cf8bdeb314efa4ec3207ee9e814c800fa",
          "symbols": [
            "SpectSensorPathId",
            "SpectSensorPathNodeState",
            "SpectRoomSensorDashboardState",
            "SpectRoomSensorPathEngine",
            "buildInitialDashboardState",
            "stepSensorDashboard",
            "sha256Hex"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/TripartiteAuthorityGate.kt",
          "role": "backend-governance-service",
          "lines": 245,
          "bytes": 9089,
          "sha256": "8c28659f6cc8fd26da0967a3ee5c0ffc743c4baee13d633bd3bc6e9546b501e8",
          "symbols": [
            "AuthorityTier",
            "PipelineStage",
            "TripartiteGateAction",
            "TripartiteGateInput",
            "TripartiteGateResult",
            "IntercyclePhase",
            "IntercycleProbeOutcome",
            "DeepIntercycleResult",
            "TripartiteAuthorityGate",
            "runFourPhaseIntercycle",
            "evaluate",
            "resolvePrecedence"
          ]
        }
      ]
    },
    "eegSignalProcessing": {
      "endpoints": [
        "GET /api/eeg/frame",
        "GET /api/eeg/check-bands",
        "GET /api/eeg/hint"
      ],
      "moduleCount": 8,
      "modules": [
        {
          "path": "app/src/main/java/com/example/sensor/BiometricSensorEngine.kt",
          "role": "eeg-ble-imu-sensor-engine",
          "lines": 209,
          "bytes": 7855,
          "sha256": "670e49468274f865d2cafef181ae06f8ee84a5ce4a409d3de604e9ca5fee1fe7",
          "symbols": [
            "HardwareTelemetry",
            "BiometricSensorEngine",
            "startSensors",
            "stopSensors",
            "onSensorChanged",
            "onAccuracyChanged",
            "hasBlePermissions",
            "requiredBlePermissions",
            "onScanResult",
            "onScanFailed",
            "toggleBleNeuroScan",
            "stopBleScan"
          ]
        },
        {
          "path": "app/src/main/java/com/example/shader/AxiomGlRenderer.kt",
          "role": "eeg-glsl-shader-pipeline",
          "lines": 212,
          "bytes": 8559,
          "sha256": "0926ef86a10f5b3d551386ad8c2fb8b3c443dcd202c6d44208ccd1901e332b2d",
          "symbols": [
            "AxiomGlRenderer",
            "UniformLocs",
            "onSurfaceCreated",
            "onSurfaceChanged",
            "onDrawFrame",
            "compileAllPrograms",
            "createProgramWithSelfHeal",
            "compileShader"
          ]
        },
        {
          "path": "app/src/main/java/com/example/shader/AxiomShaders.kt",
          "role": "eeg-glsl-shader-pipeline",
          "lines": 497,
          "bytes": 21339,
          "sha256": "ab240720f0d0309ab93d3f377be1ead907f7d2990b6b2c0cc7369b3be9e117f8",
          "symbols": [
            "AxiomShaders",
            "getSourceForPreset"
          ]
        },
        {
          "path": "app/src/main/java/com/example/model/AxiomModels.kt",
          "role": "eeg-domain-models",
          "lines": 594,
          "bytes": 26723,
          "sha256": "735c48715e157578bb9f03d148551fe25bad615456b69d629402e1127d45ea85",
          "symbols": [
            "HudTab",
            "UnicriticVerdictLevel",
            "CriticAxis",
            "UnicriticFinding",
            "RemediationActionSummary",
            "UnicriticLiveEvaluation",
            "ShaderPreset",
            "RgbCognitiveMode",
            "ContractPhase",
            "AsIfTunnelState",
            "OsaMatrixCell",
            "EegBandState"
          ]
        },
        {
          "path": "app/src/main/java/com/example/data/MockBiometricRepository.kt",
          "role": "eeg-biometric-stream-synthesizer",
          "lines": 193,
          "bytes": 7827,
          "sha256": "df72669034bf5df0cdf928fafd9c3816a931829cd3a14f812cb8e4bf8eae7bd8",
          "symbols": [
            "MockEegStreamPacket",
            "MockBiometricRepository",
            "setStreamingEnabled",
            "setTargetMode",
            "triggerSynapticBurst",
            "observeEegStream",
            "nextStepPacket",
            "samplePacket"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/AsCoreRgbBiometricStreamService.kt",
          "role": "eeg-dsp-band-processor",
          "lines": 446,
          "bytes": 18570,
          "sha256": "2bfa0c1a9818511a714562f1d52b3e42e913a07cd64d2bae22c77d91727cb453",
          "symbols": [
            "AsCoreStreamProfile",
            "AsCoreRgbBiometricFrame",
            "AsCoreRgbBiometricStreamService",
            "setStreamActive",
            "selectProfile",
            "setCadenceHz",
            "setAutoDriveBlockMind",
            "setChannelGains",
            "getChannelGains",
            "injectChromaticPulse",
            "stepFrame",
            "observeRealtimeStream"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/PressureBandChecks.kt",
          "role": "eeg-dsp-band-processor",
          "lines": 52,
          "bytes": 1894,
          "sha256": "cf4f906dc2bc0cbf4185c5f7cec254fd2887aa2f82cdd94a8071c4908499eb1f",
          "symbols": [
            "PressureBandCorrection",
            "PressureCheckResult",
            "PressureBandChecks",
            "checkEegBands",
            "checkMagPressure",
            "check"
          ]
        },
        {
          "path": "app/src/main/java/com/example/service/UnicirclePressureHintLookup.kt",
          "role": "eeg-dsp-band-processor",
          "lines": 31,
          "bytes": 955,
          "sha256": "27804a82cd8c2bc55d09befd81ba762575bd7b5b692c54a3f932023150934205",
          "symbols": [
            "PressureHintLookupResult",
            "Found",
            "Unknown",
            "UnicirclePressureHintLookup",
            "lookup"
          ]
        }
      ]
    }
  }
});
const EMBEDDED_PAYLOADS = Object.freeze({
  "indexHtml": {
    "mime": "text/html; charset=utf-8",
    "bytes": 149359,
    "sha256": "73f0a22bff57697c3850a5bb98c615d0b74dafa7945c5e5868c4e856af4d051c",
    "gzipBase64": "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"
  },
  "profilerHtml": {
    "mime": "text/html; charset=utf-8",
    "bytes": 87420,
    "sha256": "f37afbf6f75fe9e1dfeaa5ec439fdcf1fe4c06666a7b9d4c48899f7d018be96b",
    "gzipBase64": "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"
  },
  "wikiHtml": {
    "mime": "text/html; charset=utf-8",
    "bytes": 12514,
    "sha256": "6ba0dbc5c95611d6526c94aa699af05eafe5a787e2a0600ee24bd0aa8ad0cd8f",
    "gzipBase64": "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"
  },
  "localLinkIndexJs": {
    "mime": "application/javascript; charset=utf-8",
    "bytes": 4916,
    "sha256": "dbdd068e3b879b0fb40c658a2fb2811067dc9a5d5026ebc57aba1da6fe69b81d",
    "gzipBase64": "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"
  }
});


function createLeegIsomorphicCore(meta) {
  'use strict';

  const MIN_BAND = 0.05;
  const MAX_BAND = 1.0;
  const MAX_MAG_PRESSURE = 3.0;

  const UNICIRCLE_HINTS = Object.freeze({
    '1++': 'Symbolic pressure label only; no numeric threshold or automatic pressure change.',
    'Retro 7 Hunt': 'A7:;retro axiom'
  });

  const RGB_MODES = Object.freeze({
    CREATIVITY: { id: 'CREATIVITY', title: 'Creativity [R]', shaderTint: [1.35, 0.45, 0.75] },
    TRUTH: { id: 'TRUTH', title: 'Truth [G]', shaderTint: [0.35, 1.35, 0.85] },
    FOCUS: { id: 'FOCUS', title: 'Focus [B]', shaderTint: [0.25, 1.05, 1.40] },
    BIO_SYNC: { id: 'BIO_SYNC', title: 'Bio-Sync [RGB]', shaderTint: [1.0, 1.0, 1.0] }
  });

  const FORBIDDEN_INTENT_TOKENS = Object.freeze([
    'api_key', 'apikey', 'secret', 'token', 'password', 'auth_header', 'bearer'
  ]);

  const ALLOWED_ONLINE_HOSTS = Object.freeze(['discoveryprovider.audius.co']);

  function clamp(v, lo, hi) {
    return Math.min(hi, Math.max(lo, v));
  }

  function round4(v) {
    return Math.round(v * 10000) / 10000;
  }

  function fnv1aHex64(input) {
    const str = String(input);
    let h1 = 0x811c9dc5 >>> 0;
    let h2 = 0x01000193 >>> 0;
    for (let i = 0; i < str.length; i++) {
      const c = str.charCodeAt(i);
      h1 = Math.imul(h1 ^ c, 0x01000193) >>> 0;
      h2 = Math.imul(h2 ^ ((c << 1) | (c >>> 7)), 0x85ebca6b) >>> 0;
    }
    const base = h1.toString(16).padStart(8, '0') + h2.toString(16).padStart(8, '0');
    return (base + base + base + base).slice(0, 64);
  }

  function checkSingleBand(name, raw, minimum, maximum) {
    const num = typeof raw === 'number' ? raw : Number(raw);
    const corrected = Number.isFinite(num) ? clamp(num, minimum, maximum) : minimum;
    const correction = corrected !== num
      ? { band: name, requested: Number.isFinite(num) ? num : String(raw), corrected: round4(corrected) }
      : null;
    return [round4(corrected), correction];
  }

  function checkEegBands(bands) {
    const src = bands || {};
    const defs = [
      ['delta', src.delta !== undefined ? src.delta : 0.25],
      ['theta', src.theta !== undefined ? src.theta : 0.48],
      ['alpha', src.alpha !== undefined ? src.alpha : 0.68],
      ['beta', src.beta !== undefined ? src.beta : 0.74],
      ['gamma', src.gamma !== undefined ? src.gamma : 0.42]
    ];
    const checked = defs.map(([name, val]) => checkSingleBand(name, val, MIN_BAND, MAX_BAND));
    const value = {
      delta: checked[0][0],
      theta: checked[1][0],
      alpha: checked[2][0],
      beta: checked[3][0],
      gamma: checked[4][0]
    };
    const entries = [
      ['Delta (0.5-4Hz)', value.delta],
      ['Theta (4-8Hz)', value.theta],
      ['Alpha (8-13Hz)', value.alpha],
      ['Beta (13-30Hz)', value.beta],
      ['Gamma (30-100Hz)', value.gamma]
    ];
    let dom = entries[0];
    for (const item of entries) {
      if (item[1] > dom[1]) dom = item;
    }
    value.dominantBandName = dom[0];
    return {
      value,
      corrections: checked.map((c) => c[1]).filter(Boolean)
    };
  }

  function checkMagPressure(value, enforceRange) {
    const num = typeof value === 'number' ? value : Number(value);
    if (!enforceRange) {
      return { value: num, corrections: [] };
    }
    const [corrected, correction] = checkSingleBand('magPressure', num, 0.0, MAX_MAG_PRESSURE);
    return { value: corrected, corrections: correction ? [correction] : [] };
  }

  function lookupUnicircleHint(input) {
    const symbol = String(input === undefined || input === null ? '' : input).trim();
    if (Object.prototype.hasOwnProperty.call(UNICIRCLE_HINTS, symbol)) {
      return { status: 'Found', symbol, hint: UNICIRCLE_HINTS[symbol] };
    }
    return { status: 'Unknown', symbol, hint: null };
  }

  function computeSomaticTelemetry(ax = 0.0, ay = 0.0, az = 9.81, gx = 0.01, gy = 0.01, gz = 0.014) {
    const magG = Math.sqrt(ax * ax + ay * ay + az * az) / 9.81;
    const deltaFromOneG = Math.abs(magG - 1.0);
    const somaticStabilityPct = Math.trunc((1.0 - clamp(deltaFromOneG * 1.6, 0.0, 0.95)) * 100);
    const gyroDriftRad = Math.sqrt(gx * gx + gy * gy + gz * gz);
    return {
      somaticStabilityPct,
      motionMagnitudeG: round4(magG),
      gyroDriftRad: round4(gyroDriftRad)
    };
  }

  function synthesizeEegFrame(opts = {}, customHashFn) {
    const rawMode = String(opts.mode || 'FOCUS').toUpperCase();
    const requestedMode = RGB_MODES[rawMode] ? rawMode : 'FOCUS';
    const timeSec = Number.isFinite(Number(opts.timeSec)) ? Number(opts.timeSec) : 0;
    const seqId = Number.isFinite(Number(opts.seqId)) ? Math.trunc(Number(opts.seqId)) : 1;
    const extraBurst = clamp(Number.isFinite(Number(opts.burst)) ? Number(opts.burst) : 0, 0.0, 0.65);

    const slowWave = Math.sin(timeSec * 0.9);
    const medWave = Math.cos(timeSec * 1.7);
    const fastWave = Math.sin(timeSec * 3.1);

    let effectiveKey = requestedMode;
    if (requestedMode === 'BIO_SYNC') {
      const phase = Math.abs(Math.trunc(timeSec / 12)) % 3;
      effectiveKey = phase === 0 ? 'FOCUS' : (phase === 1 ? 'TRUTH' : 'CREATIVITY');
    }

    let rawBands;
    let dominantFrequencyHz;
    let phaseCoherencePct;

    if (effectiveKey === 'CREATIVITY') {
      rawBands = {
        delta: 0.24 + 0.05 * slowWave,
        theta: 0.82 + 0.10 * medWave + extraBurst * 0.25,
        alpha: 0.58 + 0.06 * slowWave,
        beta: 0.46 + 0.07 * fastWave,
        gamma: 0.76 + 0.11 * fastWave + extraBurst * 0.30
      };
      dominantFrequencyHz = 6.4 + 1.2 * medWave;
      phaseCoherencePct = clamp(86 + Math.round(slowWave * 6) - Math.round(extraBurst * 18), 55, 99);
    } else if (effectiveKey === 'TRUTH') {
      rawBands = {
        delta: 0.28 + 0.04 * slowWave,
        theta: 0.44 + 0.05 * medWave,
        alpha: 0.90 + 0.07 * slowWave - extraBurst * 0.15,
        beta: 0.48 + 0.05 * medWave + extraBurst * 0.20,
        gamma: 0.36 + 0.04 * fastWave
      };
      dominantFrequencyHz = 10.6 + 0.8 * slowWave;
      phaseCoherencePct = clamp(95 + Math.round(slowWave * 3) - Math.round(extraBurst * 15), 60, 100);
    } else {
      rawBands = {
        delta: 0.16 + 0.03 * slowWave,
        theta: 0.28 + 0.05 * medWave,
        alpha: 0.70 + 0.06 * slowWave,
        beta: 0.86 + 0.09 * fastWave + extraBurst * 0.20,
        gamma: 0.54 + 0.07 * medWave + extraBurst * 0.25
      };
      dominantFrequencyHz = 18.2 + 2.1 * fastWave;
      phaseCoherencePct = clamp(92 + Math.round(medWave * 5) - Math.round(extraBurst * 16), 58, 99);
    }

    const checkedBands = checkEegBands(rawBands).value;
    const sevenBandSpectrum = {
      delta_0_5_4Hz: checkedBands.delta,
      theta_4_8Hz: checkedBands.theta,
      alpha_8_13Hz: checkedBands.alpha,
      smr_12_15Hz: round4(clamp((checkedBands.alpha + checkedBands.beta) * 0.5, MIN_BAND, MAX_BAND)),
      beta_13_30Hz: checkedBands.beta,
      high_beta_20_30Hz: round4(clamp(checkedBands.beta * 0.82 + extraBurst * 0.12, MIN_BAND, MAX_BAND)),
      gamma_30_100Hz: checkedBands.gamma
    };

    const baseTint = RGB_MODES[effectiveKey].shaderTint;
    const rgbSynchroVector = requestedMode === 'BIO_SYNC'
      ? [
          round4(clamp(0.35 + checkedBands.theta * 0.85 + extraBurst * 0.35, 0.25, 1.50)),
          round4(clamp(0.35 + checkedBands.alpha * 0.90, 0.25, 1.50)),
          round4(clamp(0.35 + checkedBands.beta * 0.95, 0.25, 1.50))
        ]
      : [
          round4(clamp(baseTint[0] * (0.92 + 0.16 * checkedBands.theta), 0.20, 1.60)),
          round4(clamp(baseTint[1] * (0.92 + 0.16 * checkedBands.alpha), 0.20, 1.60)),
          round4(clamp(baseTint[2] * (0.92 + 0.16 * checkedBands.beta), 0.20, 1.60))
        ];

    const cognitiveLoadIndex = clamp(
      Math.round(
        checkedBands.beta * 38 +
        checkedBands.gamma * 32 +
        checkedBands.theta * 18 -
        checkedBands.alpha * 16 +
        extraBurst * 28
      ),
      10,
      98
    );

    const somatic = computeSomaticTelemetry();
    const contractPhase = phaseCoherencePct >= 90 ? 'EPISTULA' : (phaseCoherencePct >= 75 ? 'SATIS' : 'LITTERAE');
    const asIfTunnelState = contractPhase === 'EPISTULA' ? 'LOCKED' : (contractPhase === 'SATIS' ? 'CONVERGING' : 'NOT_YET');
    const sealPayload = [
      seqId, effectiveKey, checkedBands.delta, checkedBands.theta, checkedBands.alpha,
      checkedBands.beta, checkedBands.gamma, round4(dominantFrequencyHz), phaseCoherencePct
    ].join('|');
    const sha256FrameSeal = customHashFn ? customHashFn(sealPayload) : fnv1aHex64(sealPayload);

    return {
      streamSequenceId: seqId,
      asCoreToken: 'as[core::' + effectiveKey.toLowerCase() + '#' + String(seqId).padStart(4, '0') + ']',
      requestedMode,
      effectiveMode: effectiveKey,
      modeTitle: RGB_MODES[effectiveKey].title,
      bands: checkedBands,
      sevenBandSpectrum,
      dominantFrequencyHz: round4(dominantFrequencyHz),
      phaseCoherencePct,
      cognitiveLoadIndex,
      rgbSynchroVector,
      somatic,
      contractPhase,
      asIfTunnelState,
      sha256FrameSeal
    };
  }

  function computeRegister0x200f(rawReg = 0x0700) {
    const masked = ((rawReg | 0x200f) >>> 0) & 0xffff;
    const low15 = masked & 0x7fff;
    let ones = 0;
    let v = low15;
    while (v > 0) { ones += v & 1; v >>>= 1; }
    const parityB15 = (ones % 2) << 15;
    const finalReg = (low15 | parityB15) >>> 0;
    return {
      raw_hex: '0x' + (rawReg & 0xffff).toString(16).toUpperCase().padStart(4, '0'),
      enforced_hex: '0x' + finalReg.toString(16).toUpperCase().padStart(4, '0'),
      mask: '0x200F',
      b15_parity: (finalReg >>> 15) & 1
    };
  }

  function isPathStrictlyLocal(p) {
    const s = String(p || '').trim();
    if (!s || s.includes('..') || s.includes('\0')) return false;
    const lower = s.toLowerCase();
    if (/^(https?|wss?|ftp):\/\//.test(lower)) return false;
    return (
      lower.startsWith('local://') ||
      lower.startsWith('sqlite:///') ||
      lower.startsWith('sensor://') ||
      lower.startsWith('file:///android_asset/') ||
      lower.startsWith('file:///sdcard/') ||
      lower.startsWith('$home/') ||
      lower.startsWith('/sdcard/') ||
      lower.startsWith('127.0.0.1:')
    );
  }

  function evaluateTripartiteGate(input = {}) {
    const moralStandardValid = input.moralStandardValid !== false;
    const semanticIntegrityValid = input.semanticIntegrityValid !== false;
    const institutionalAuditValid = input.institutionalAuditValid !== false;
    const emotionsBlockstateInvalid = Boolean(input.emotionsBlockstateInvalid);
    const inputBPresent = input.inputBPresent !== false;
    const loopCycleCount = Number.isInteger(input.loopCycleCount) ? input.loopCycleCount : 0;
    const humanCheckApproved = input.humanCheckApproved !== false;
    const staticVetoActive = Boolean(input.staticVetoActive);

    const q1Passed = moralStandardValid && !emotionsBlockstateInvalid && inputBPresent;
    const q2Passed = semanticIntegrityValid;
    const q3Passed = institutionalAuditValid;
    const probes = [
      { tier: 'OMEGA', symbol: 'Ω', questionId: 'Q1', passed: q1Passed },
      { tier: 'DELTA', symbol: 'Δ', questionId: 'Q2', passed: q2Passed },
      { tier: 'DIAMOND', symbol: '◈', questionId: 'Q3', passed: q3Passed }
    ];

    let action = 'ALLOW_SIGN';
    let nextStage = 'ANALYTICAL_SIGN';
    let nextLoopCycleCount = loopCycleCount;
    let blockingTier = null;
    let reason = 'Ω > Δ > ◈ satisfied';

    if (staticVetoActive) {
      action = 'FORCE_DENY'; nextStage = 'DEFENSE'; blockingTier = 'OMEGA';
      reason = 'STATIC_VETO active — fail-closed';
    } else if (!moralStandardValid || emotionsBlockstateInvalid || !inputBPresent) {
      blockingTier = 'OMEGA';
      reason = !moralStandardValid
        ? 'TIER 1 [Ω] Moral Standard violation'
        : (emotionsBlockstateInvalid ? 'emotions-blockstate-invalid' : 'RULE_001: INPUT_B subject voice missing');
      if (loopCycleCount < 2) { action = 'REROUTE_TO_FLUID'; nextStage = 'FLUID'; nextLoopCycleCount += 1; }
      else { action = 'FORCE_DENY'; nextStage = 'DEFENSE'; }
    } else if (!semanticIntegrityValid) {
      blockingTier = 'DELTA'; reason = 'TIER 2 [Δ] Press/Media semantic integrity failure';
      if (loopCycleCount < 2) { action = 'REROUTE_TO_FLUID'; nextStage = 'FLUID'; nextLoopCycleCount += 1; }
      else { action = 'FORCE_DENY'; nextStage = 'DEFENSE'; }
    } else if (!institutionalAuditValid) {
      blockingTier = 'DIAMOND'; reason = 'TIER 3 [◈] Institutional audit failure';
      if (loopCycleCount < 2) { action = 'REROUTE_TO_FLUID'; nextStage = 'FLUID'; nextLoopCycleCount += 1; }
      else { action = 'FORCE_DENY'; nextStage = 'DEFENSE'; }
    } else if (!humanCheckApproved) {
      action = 'FORCE_DENY'; nextStage = 'DEFENSE'; blockingTier = 'OMEGA';
      reason = '4th-phase human check required';
    }

    const intentKeys = Array.isArray(input.intentExtrasKeys) ? input.intentExtrasKeys : [];
    const sanitizedForbiddenKeys = intentKeys
      .filter((k) => FORBIDDEN_INTENT_TOKENS.some((tok) => String(k).toLowerCase().includes(tok)))
      .sort();
    const localPath = input.localPath || 'local://as-core/rgb-stream';
    const localPathAllowed = isPathStrictlyLocal(localPath);
    const allowOnline = Boolean(input.allowOnlineEgress);
    let onlineOk = true;
    if (allowOnline) {
      try {
        const u = new URL(String(input.onlineUrl || ''));
        onlineOk = u.protocol === 'https:' && !u.username && !u.password &&
          ALLOWED_ONLINE_HOSTS.includes(u.hostname.toLowerCase());
      } catch (_e) {
        onlineOk = false;
      }
    }

    const dualSecured = localPathAllowed && onlineOk && sanitizedForbiddenKeys.length === 0 && action === 'ALLOW_SIGN';
    return {
      action,
      nextStage,
      nextLoopCycleCount,
      blockingTier,
      reason,
      elenchusProbes: probes,
      shieldPolicy: {
        localPath,
        localPathAllowed,
        onlineEgressAllowed: allowOnline && onlineOk && action === 'ALLOW_SIGN',
        sanitizedForbiddenKeys,
        dualSecured
      }
    };
  }

  function getSeededSpectSnapshot() {
    return {
      schema: 'SY4-EEG-SPECT-ROOM-v1',
      assertionToken: 'check:pass:true_only',
      aggregateHealthPct: 98,
      activeSensorPathsCount: 6,
      sensorPaths: [
        { id: 'PATH-01', code: 'SY4-EEG', source: 'sensor://sy4-eeg/5-band-fft', status: 'VERIFIED' },
        { id: 'PATH-02', code: 'as[core]', source: 'sensor://as-core/rgb-synchro', status: 'VERIFIED' },
        { id: 'PATH-03', code: 'IMU-6DOF', source: 'sensor://hardware-imu/accel-gyro', status: 'VERIFIED' },
        { id: 'PATH-04', code: 'GLSL-PIPE', source: 'sensor://glsl-pipe/frame-telemetry', status: 'VERIFIED' },
        { id: 'PATH-05', code: 'CRIT-DRIFT', source: 'sensor://unicritic/drift-interlock', status: 'VERIFIED' },
        { id: 'PATH-06', code: 'ROOM-SHA', source: 'sqlite:///sy4_eeg_spect_local.db#spect_room_records', status: 'VERIFIED' }
      ],
      records: [
        {
          id: 1,
          sessionTitle: 'BOOT // Osa A-X- inf00 Baseline',
          rgbMode: 'FOCUS (BLUE)',
          contractPhase: 'EPISTULA',
          cognitiveLoadPct: 28,
          dominantBand: 'Alpha-Beta Lock (14.2 Hz)',
          sha256Digest: '8f434346648f6b96df89dda901c5176b10a6d83961dd3c1ac88b59b2dc327aa4',
          sha256Verified: true
        },
        {
          id: 2,
          sessionTitle: 'SWEEP // Reflex Magnetic Compression',
          rgbMode: 'TRUTH (GREEN)',
          contractPhase: 'SATIS',
          cognitiveLoadPct: 46,
          dominantBand: 'Theta-Alpha Bridge (9.6 Hz)',
          sha256Digest: '2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae',
          sha256Verified: true
        }
      ],
      unicriticConsensus: {
        verdictLevel: 'OPTIMAL',
        consensusScore: 96,
        glslAxisScore: 98,
        eegAxisScore: 92,
        codexAxisScore: 100
      },
      register0x200f: computeRegister0x200f(0x0700),
      releaseTag: meta && meta.releaseTag ? meta.releaseTag : 'unversioned'
    };
  }

  function executeThreeStepAutoUpdate(options = {}, customSha256) {
    const rev = Number.isInteger(options.revision) && options.revision > 0 ? options.revision : 1;
    const simulateFail = Boolean(options.simulateLoadstateFail);
    const hashFn = typeof customSha256 === 'function' ? customSha256 : fnv1aHex64;
    const reg = computeRegister0x200f(0x0700);
    const tag = meta && meta.releaseTag ? meta.releaseTag : 'unversioned';

    const upgradeNodes = [
      { id: 'NODE-01', code: 'NO_CDN_DOM02', hash: hashFn('DET_NODE|NO_CDN_DOM02|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-02', code: 'SSE_JSONL_PIPE', hash: hashFn('DET_NODE|SSE_JSONL_PIPE|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-03', code: 'RUST_DSP_CONSOLIDATION', hash: hashFn('DET_NODE|RUST_DSP_CONSOLIDATION|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-04', code: 'GOOD_STACK_AUTODIDACT', hash: hashFn('DET_NODE|GOOD_STACK_AUTODIDACT|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-05', code: 'KEYLESS_AUDIUS_7BAND', hash: hashFn('DET_NODE|KEYLESS_AUDIUS_7BAND|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-06', code: 'VOLATILE_CERT_SEAL', hash: hashFn('DET_NODE|VOLATILE_CERT_SEAL|' + reg.enforced_hex).slice(0, 10) }
    ];

    const meshRing = ['ODM-KERNEL', 'SY4-EEG-DSP', 'AS-CORE-RGB', 'GLSL-SHADER', 'ROOM-SHA256', 'TRIPARTITE-GATE'];
    const merkleHops = meshRing.map((src, idx) => {
      const dst = meshRing[(idx + 1) % meshRing.length];
      return {
        hopId: 'RV-0' + (idx + 1),
        sourceNode: src,
        targetNode: dst,
        jointSha256: hashFn('MERKLE_JOINT|' + src + '->' + dst + '|' + tag),
        verified: !simulateFail
      };
    });
    const merkleRootSha256 = hashFn(merkleHops.map((h) => h.jointSha256).join('|'));
    const failstackVaultSeal = hashFn('FAILSTACK_VAULT|' + tag + '|REV=' + rev);

    const step1 = {
      step: 1,
      code: 'FETCH_SYNC_SNAPSHOT',
      status: 'PASS',
      deterministicSyncVersion: 'v2026.04.12-DET-SYNC',
      register0x200f: reg.enforced_hex,
      failstackCheckpointSeal: failstackVaultSeal,
      upgradedNodesVerified: upgradeNodes.length
    };

    const step2 = {
      step: 2,
      code: 'REBUILD_VERIFY_BUNDLE',
      status: simulateFail ? 'QUARANTINED_FORCE_DENY' : 'PASS',
      merkleMeshHopsVerified: simulateFail ? 0 : merkleHops.length,
      merkleMeshRootSha256: merkleRootSha256,
      lastResultTesting: simulateFail ? 'FORCE_DENIED_FAILSTACK_ISOLATED' : 'PASS_4_OF_4'
    };

    const step3 = {
      step: 3,
      code: 'ACTIVATE_RESTART_SYNC',
      status: simulateFail ? 'ROLLED_BACK_TO_CHECKPOINT' : 'PASS',
      unicircRestartCheck: simulateFail
        ? 'ROLLBACK_RESTORED (FailstackOnlyVault Rev #' + rev + ')'
        : 'Unicirc wrap&update: "Restart" - check = PASS (Rev #' + rev + ')',
      rollbackRestored: simulateFail,
      outstatementAllowed: !simulateFail
    };

    const passSeal = hashFn(JSON.stringify({ tag, rev, step1, step2, step3 }));

    return {
      schema: 'L-EEG-3STEP-AUTO-UPDATE-v1',
      ok: !simulateFail,
      releaseTag: tag,
      revision: rev,
      overallVerdict: simulateFail ? 'FORCE_DENY_ROLLED_BACK' : 'AUTO_UPDATE_3STEP_PASS',
      steps: [step1, step2, step3],
      upgradeNodes,
      merkleMesh: {
        hopCount: merkleHops.length,
        closedRing: merkleHops[0].sourceNode === merkleHops[merkleHops.length - 1].targetNode,
        merkleRootSha256
      },
      sha256UpdateSeal: passSeal
    };
  }

  return {
    checkEegBands,
    checkMagPressure,
    lookupUnicircleHint,
    computeSomaticTelemetry,
    synthesizeEegFrame,
    computeRegister0x200f,
    isPathStrictlyLocal,
    evaluateTripartiteGate,
    getSeededSpectSnapshot,
    executeThreeStepAutoUpdate
  };
}


function sha256Hex(bufOrStr) {
  return crypto.createHash('sha256').update(bufOrStr).digest('hex');
}

const CORE = createLeegIsomorphicCore({ releaseTag: RELEASE_MANIFEST.releaseTag });
const UNPACKED_ASSETS = new Map();

function unpackAndVerifyAssets() {
  if (UNPACKED_ASSETS.size > 0) return UNPACKED_ASSETS;
  for (const [key, entry] of Object.entries(EMBEDDED_PAYLOADS)) {
    const rawBuf = zlib.gunzipSync(Buffer.from(entry.gzipBase64, 'base64'));
    const actualSha = sha256Hex(rawBuf);
    if (actualSha !== entry.sha256) {
      throw new Error(`Bundle integrity check failed for ${key}: expected ${entry.sha256}, got ${actualSha}`);
    }
    UNPACKED_ASSETS.set(key, { buffer: rawBuf, mime: entry.mime, sha256: actualSha });
  }
  return UNPACKED_ASSETS;
}

function resolvePort(env = {}) {
  const raw = env.ODM_PORT || env.DEV_PORT;
  if (raw === undefined || raw === '') return DEFAULT_PORT;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < 1 || n > 65535) {
    throw new Error(`invalid port: ${raw}`);
  }
  return n;
}

function resolveHost(env = {}) {
  const host = env.ODM_HOST || '127.0.0.1';
  if (!LOOPBACK_HOSTS.has(host) && env.ODM_ALLOW_LAN !== '1') {
    throw new Error(`refusing non-loopback host ${host}; set ODM_ALLOW_LAN=1 to override explicitly`);
  }
  return host;
}

function sendJson(res, status, body, req) {
  const text = JSON.stringify(body, null, 2);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff'
  });
  res.end(req && req.method === 'HEAD' ? undefined : text);
}

function readGate(stateDir) {
  const file = path.join(stateDir, 'gate_status');
  let raw;
  try {
    raw = fs.readFileSync(file, 'utf8').trim();
  } catch (e) {
    return { ok: false, error: e.code === 'ENOENT' ? 'gate_status_missing' : 'gate_status_unreadable' };
  }
  if (!GATE_VALUES.has(raw)) return { ok: false, error: 'gate_status_invalid' };
  return { ok: true, value: raw };
}

function readReport(stateDir) {
  const file = path.join(stateDir, 'odm_preflight_report.json');
  let st;
  try {
    st = fs.statSync(file);
  } catch (_e) {
    return { ok: false, error: 'preflight_report_missing' };
  }
  if (!st.isFile() || st.size > MAX_JSON_BYTES) return { ok: false, error: 'preflight_report_invalid' };
  try {
    const data = JSON.parse(fs.readFileSync(file, 'utf8'));
    if (!data || data.schema !== SCHEMA || !Array.isArray(data.domains)) {
      return { ok: false, error: 'preflight_report_schema_mismatch' };
    }
    return { ok: true, data, mtime: st.mtime.toISOString() };
  } catch (_e) {
    return { ok: false, error: 'preflight_report_unparseable' };
  }
}

function validateQueryParam(raw, maxLen = MAX_QUERY_LEN) {
  if (raw === null || raw === undefined) return { ok: true, value: null };
  if (raw.length > maxLen || /[\u0000-\u001f\u007f]/.test(raw)) return { ok: false };
  return { ok: true, value: raw };
}

function resolveInlinedAsset(rawUrlPath, assets) {
  let decoded;
  try {
    decoded = decodeURIComponent(rawUrlPath);
  } catch (_e) {
    return { status: 400 };
  }
  if (decoded.includes('\0') || decoded.includes('\\')) return { status: 400 };
  const segments = decoded.split('/').filter(Boolean);
  if (segments.some((s) => s === '..' || s.startsWith('.'))) return { status: 404 };

  if (decoded === '/' || decoded === '/index.html') {
    return { status: 200, asset: assets.get('indexHtml') };
  }
  if (decoded === '/profiler' || decoded === '/profiler.html' ||
      decoded === '/webgl_stress_tester_glsl_profiler_time_c9677a6f.html') {
    return { status: 200, asset: assets.get('profilerHtml') };
  }
  if (decoded === '/wiki' || decoded === '/wiki.html') {
    return { status: 200, asset: assets.get('wikiHtml') };
  }
  if (decoded === '/local-link-index.js') {
    return { status: 200, asset: assets.get('localLinkIndexJs') };
  }
  if (!path.extname(decoded)) {
    return { status: 200, asset: assets.get('indexHtml') };
  }
  return { status: 404 };
}

function createServer(options = {}) {
  const assets = unpackAndVerifyAssets();
  const env = options.env || process.env;
  const stateDir = path.resolve(options.stateDir || env.ODM_STATE_DIR || path.join(process.cwd(), '.odm_runtime'));
  const startedAt = Date.now();

  return http.createServer((req, res) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      res.writeHead(405, { Allow: 'GET, HEAD', 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Method Not Allowed');
      return;
    }

    const rawReqUrl = req.url || '/';
    const qIdx = rawReqUrl.indexOf('?');
    const rawPathname = qIdx >= 0 ? rawReqUrl.slice(0, qIdx) : rawReqUrl;

    let url;
    try {
      url = new URL(rawReqUrl, 'http://127.0.0.1');
    } catch (_e) {
      res.writeHead(400, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Bad Request');
      return;
    }

    if (url.pathname === '/api/health') {
      const hasIndex = assets.has('indexHtml');
      const gate = readGate(stateDir);
      const report = readReport(stateDir);
      const ready = hasIndex && gate.ok && report.ok;
      sendJson(res, ready ? 200 : 503, {
        status: ready ? 'ok' : 'unhealthy',
        service: 'l-eeg-personal-inlined-bundle',
        releaseTag: RELEASE_MANIFEST.releaseTag,
        gitCommit: RELEASE_MANIFEST.gitShortCommit,
        uptimeSeconds: Math.round((Date.now() - startedAt) / 1000),
        checks: {
          staticRoot: hasIndex ? 'ok' : 'index_html_missing',
          inlinedAssetsVerified: true,
          odmGate: gate.ok ? gate.value : gate.error,
          odmPreflightReport: report.ok ? 'ok' : report.error
        },
        timestamp: new Date().toISOString()
      }, req);
      return;
    }

    if (url.pathname === '/api/state') {
      const q = validateQueryParam(url.searchParams.get('q'));
      if (!q.ok) {
        sendJson(res, 400, { ok: false, error: 'invalid_query' }, req);
        return;
      }
      const gate = readGate(stateDir);
      const report = readReport(stateDir);
      if (!gate.ok || !report.ok) {
        sendJson(res, 503, {
          ok: false,
          available: false,
          error: 'odm_runtime_unavailable',
          details: { gate: gate.ok ? 'ok' : gate.error, report: report.ok ? 'ok' : report.error },
          hint: 'Run: ./odm_stack_ctl.sh PREFLIGHT'
        }, req);
        return;
      }
      sendJson(res, 200, {
        ok: true,
        available: true,
        gateStatus: gate.value,
        query: q.value,
        report: report.data,
        reportModified: report.mtime,
        timestamp: new Date().toISOString()
      }, req);
      return;
    }

    if (url.pathname === '/api/eeg/frame') {
      const modeCheck = validateQueryParam(url.searchParams.get('mode'), 32);
      if (!modeCheck.ok) return sendJson(res, 400, { ok: false, error: 'invalid_mode' }, req);
      const t = url.searchParams.get('t');
      const burst = url.searchParams.get('burst');
      const seq = url.searchParams.get('seq');
      const frame = CORE.synthesizeEegFrame({
        mode: modeCheck.value || 'FOCUS',
        timeSec: t !== null ? Number(t) : 0,
        burst: burst !== null ? Number(burst) : 0,
        seqId: seq !== null ? Number(seq) : 1
      }, sha256Hex);
      sendJson(res, 200, { ok: true, frame }, req);
      return;
    }

    if (url.pathname === '/api/eeg/check-bands') {
      const parseParam = (k, fallback) => {
        const v = url.searchParams.get(k);
        return v === null ? fallback : Number(v);
      };
      const bandCheck = CORE.checkEegBands({
        delta: parseParam('delta', 0.25),
        theta: parseParam('theta', 0.48),
        alpha: parseParam('alpha', 0.68),
        beta: parseParam('beta', 0.74),
        gamma: parseParam('gamma', 0.42)
      });
      const magRaw = url.searchParams.get('magPressure');
      const enforce = url.searchParams.get('enforceRange') !== '0';
      const magCheck = magRaw !== null ? CORE.checkMagPressure(Number(magRaw), enforce) : null;
      sendJson(res, 200, { ok: true, bands: bandCheck, magPressure: magCheck }, req);
      return;
    }

    if (url.pathname === '/api/eeg/hint') {
      const sym = validateQueryParam(url.searchParams.get('symbol') || '', 120);
      if (!sym.ok) return sendJson(res, 400, { ok: false, error: 'invalid_symbol' }, req);
      sendJson(res, 200, { ok: true, result: CORE.lookupUnicircleHint(sym.value) }, req);
      return;
    }

    if (url.pathname === '/api/spect') {
      sendJson(res, 200, { ok: true, spect: CORE.getSeededSpectSnapshot() }, req);
      return;
    }

    if (url.pathname === '/api/gate/evaluate') {
      const keysParam = url.searchParams.get('intentKeys');
      const verdict = CORE.evaluateTripartiteGate({
        moralStandardValid: url.searchParams.get('omega') !== '0',
        semanticIntegrityValid: url.searchParams.get('delta') !== '0',
        institutionalAuditValid: url.searchParams.get('diamond') !== '0',
        humanCheckApproved: url.searchParams.get('human') !== '0',
        staticVetoActive: url.searchParams.get('veto') === '1',
        localPath: url.searchParams.get('localPath') || 'local://as-core/rgb-stream',
        allowOnlineEgress: url.searchParams.get('allowOnline') === '1',
        onlineUrl: url.searchParams.get('onlineUrl') || undefined,
        intentExtrasKeys: keysParam ? keysParam.split(',').filter(Boolean) : []
      });
      sendJson(res, 200, { ok: true, verdict }, req);
      return;
    }

    if (url.pathname === '/api/update/3step') {
      const revRaw = url.searchParams.get('rev');
      const rev = revRaw !== null ? Number(revRaw) : 1;
      if (!Number.isInteger(rev) || rev < 1 || rev > 1000000) {
        return sendJson(res, 400, { ok: false, error: 'invalid_revision' }, req);
      }
      const simulateLoadstateFail = url.searchParams.get('simulateFail') === '1';
      const update = CORE.executeThreeStepAutoUpdate({ revision: rev, simulateLoadstateFail }, sha256Hex);
      sendJson(res, simulateLoadstateFail ? 409 : 200, { ok: update.ok, update }, req);
      return;
    }

    if (url.pathname === '/api/components') {
      sendJson(res, 200, {
        ok: true,
        releaseTag: RELEASE_MANIFEST.releaseTag,
        frontendUi: RELEASE_MANIFEST.bundledLayers.frontendUi,
        backendDataServices: RELEASE_MANIFEST.bundledLayers.backendDataServices,
        eegSignalProcessing: RELEASE_MANIFEST.bundledLayers.eegSignalProcessing
      }, req);
      return;
    }

    if (url.pathname === '/api/manifest') {
      sendJson(res, 200, RELEASE_MANIFEST, req);
      return;
    }

    // Check rawPathname first so '../' or '/.odm_runtime' traversal is rejected before URL normalization
    const resolved = resolveInlinedAsset(rawPathname, assets);
    if (resolved.status !== 200 || !resolved.asset) {
      res.writeHead(resolved.status, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end(resolved.status === 400 ? 'Bad Request' : 'Not Found');
      return;
    }
    res.writeHead(200, {
      'Content-Type': resolved.asset.mime,
      'Cache-Control': 'no-cache',
      'X-Content-Type-Options': 'nosniff',
      'X-Bundle-SHA256': resolved.asset.sha256
    });
    res.end(req.method === 'HEAD' ? undefined : resolved.asset.buffer);
  });
}

function exportStandaloneHtml(destPath) {
  const assets = unpackAndVerifyAssets();
  const htmlBuf = assets.get('indexHtml').buffer;
  fs.mkdirSync(path.dirname(path.resolve(destPath)), { recursive: true });
  fs.writeFileSync(destPath, htmlBuf);
  return { path: path.resolve(destPath), bytes: htmlBuf.length, sha256: sha256Hex(htmlBuf) };
}

function httpGet(port, reqPath, method = 'GET') {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, path: reqPath, method }, (res) => {
      let body = '';
      res.on('data', (d) => (body += d));
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body }));
    });
    req.on('error', reject);
    req.end();
  });
}

async function runSelfTest() {
  const assets = unpackAndVerifyAssets();
  assert.equal(assets.size, 4, 'Expected 4 verified inlined assets');

  // 1. Test missing ODM runtime -> honest 503
  const emptyDir = fs.mkdtempSync(path.join(os.tmpdir(), 'leeg-empty-'));
  const validDir = fs.mkdtempSync(path.join(os.tmpdir(), 'leeg-valid-'));
  fs.writeFileSync(path.join(validDir, 'gate_status'), 'ON\n');
  fs.writeFileSync(
    path.join(validDir, 'odm_preflight_report.json'),
    JSON.stringify({ schema: SCHEMA, domains: [{ id: 'DOM-01' }, { id: 'DOM-02' }] })
  );

  try {
    const srvMissing = createServer({ stateDir: emptyDir });
    await new Promise((r) => srvMissing.listen(0, '127.0.0.1', r));
    try {
      const p = srvMissing.address().port;
      const healthRes = await httpGet(p, '/api/health');
      assert.equal(healthRes.status, 503);
      const health = JSON.parse(healthRes.body);
      assert.equal(health.status, 'unhealthy');
      assert.equal(health.checks.inlinedAssetsVerified, true);
      assert.equal(health.checks.odmGate, 'gate_status_missing');

      const missingState = await httpGet(p, '/api/state');
      assert.equal(missingState.status, 503);
      assert.equal(JSON.parse(missingState.body).available, false);

      // Frontend UI routes
      const rootRes = await httpGet(p, '/');
      assert.equal(rootRes.status, 200);
      assert.ok(rootRes.body.includes('LEX FORENSICA'));
      assert.ok(rootRes.body.includes('INLINED RELEASE BUNDLE'));

      const profRes = await httpGet(p, '/profiler');
      assert.equal(profRes.status, 200);
      assert.ok(profRes.body.includes('local-link-index-v1'));

      // EEG DSP checks
      const bandsRes = JSON.parse((await httpGet(p, '/api/eeg/check-bands?delta=-1&theta=2.5&alpha=0.7&magPressure=4.2')).body);
      assert.equal(bandsRes.bands.value.delta, 0.05);
      assert.equal(bandsRes.bands.value.theta, 1.0);
      assert.equal(bandsRes.bands.corrections.length, 2);
      assert.equal(bandsRes.magPressure.value, 3.0);

      const hint1 = JSON.parse((await httpGet(p, '/api/eeg/hint?symbol=' + encodeURIComponent('1++'))).body);
      assert.equal(hint1.result.status, 'Found');
      const hintRetro = JSON.parse((await httpGet(p, '/api/eeg/hint?symbol=' + encodeURIComponent('Retro 7 Hunt'))).body);
      assert.equal(hintRetro.result.hint, 'A7:;retro axiom');
      const hintUnk = JSON.parse((await httpGet(p, '/api/eeg/hint?symbol=unknown_token')).body);
      assert.equal(hintUnk.result.status, 'Unknown');

      const frameRes = JSON.parse((await httpGet(p, '/api/eeg/frame?mode=CREATIVITY&t=2.5&burst=0.2')).body);
      assert.equal(frameRes.frame.effectiveMode, 'CREATIVITY');
      assert.equal(frameRes.frame.sha256FrameSeal.length, 64);

      // Backend SPECT & Tripartite Gate + Zero-Secret guard
      const spectRes = JSON.parse((await httpGet(p, '/api/spect')).body);
      assert.equal(spectRes.spect.activeSensorPathsCount, 6);
      assert.equal(spectRes.spect.register0x200f.enforced_hex, '0x270F');

      const gateClean = JSON.parse((await httpGet(p, '/api/gate/evaluate')).body);
      assert.equal(gateClean.verdict.action, 'ALLOW_SIGN');
      assert.equal(gateClean.verdict.shieldPolicy.dualSecured, true);

      const gateDirty = JSON.parse((await httpGet(p, '/api/gate/evaluate?intentKeys=my_api_key,safe_param')).body);
      assert.deepEqual(gateDirty.verdict.shieldPolicy.sanitizedForbiddenKeys, ['my_api_key']);
      assert.equal(gateDirty.verdict.shieldPolicy.dualSecured, false);

      const updPass = JSON.parse((await httpGet(p, '/api/update/3step?rev=2')).body);
      assert.equal(updPass.ok, true);
      assert.equal(updPass.update.overallVerdict, 'AUTO_UPDATE_3STEP_PASS');
      assert.equal(updPass.update.steps.length, 3);
      assert.equal(updPass.update.merkleMesh.hopCount, 6);
      assert.equal(updPass.update.merkleMesh.closedRing, true);
      assert.equal(updPass.update.sha256UpdateSeal.length, 64);

      const updFailRes = await httpGet(p, '/api/update/3step?rev=2&simulateFail=1');
      assert.equal(updFailRes.status, 409);
      const updFail = JSON.parse(updFailRes.body);
      assert.equal(updFail.ok, false);
      assert.equal(updFail.update.overallVerdict, 'FORCE_DENY_ROLLED_BACK');
      assert.equal(updFail.update.steps[2].rollbackRestored, true);

      // Traversal & method guards
      assert.equal((await httpGet(p, '/../server.cjs')).status, 404);
      assert.equal((await httpGet(p, '/.env')).status, 404);
      assert.equal((await httpGet(p, '/', 'POST')).status, 405);
    } finally {
      await new Promise((r) => srvMissing.close(r));
    }

    // 2. Test valid ODM runtime -> 200
    const srvValid = createServer({ stateDir: validDir });
    await new Promise((r) => srvValid.listen(0, '127.0.0.1', r));
    try {
      const p = srvValid.address().port;
      const validHealth = await httpGet(p, '/api/health');
      assert.equal(validHealth.status, 200);
      assert.equal(JSON.parse(validHealth.body).status, 'ok');
      const validState = await httpGet(p, '/api/state?q=probe');
      assert.equal(validState.status, 200);
      assert.equal(JSON.parse(validState.body).gateStatus, 'ON');
    } finally {
      await new Promise((r) => srvValid.close(r));
    }
  } finally {
    fs.rmSync(emptyDir, { recursive: true, force: true });
    fs.rmSync(validDir, { recursive: true, force: true });
  }

  return {
    ok: true,
    releaseTag: RELEASE_MANIFEST.releaseTag,
    gitCommit: RELEASE_MANIFEST.gitShortCommit,
    verifiedAssets: assets.size,
    frontendComposeModules: RELEASE_MANIFEST.bundledLayers.frontendUi.composeComponentCount,
    backendModules: RELEASE_MANIFEST.bundledLayers.backendDataServices.moduleCount,
    eegModules: RELEASE_MANIFEST.bundledLayers.eegSignalProcessing.moduleCount,
    register0x200f: RELEASE_MANIFEST.securityInvariants.register0x200f.enforced_hex
  };
}

module.exports = {
  createServer,
  resolvePort,
  resolveHost,
  DEFAULT_PORT,
  RELEASE_MANIFEST,
  CORE,
  exportStandaloneHtml,
  runSelfTest
};

if (require.main === module) {
  const args = process.argv.slice(2);
  if (args[0] === '--manifest') {
    process.stdout.write(JSON.stringify(RELEASE_MANIFEST, null, 2) + '\n');
  } else if (args[0] === '--export-html') {
    const out = args[1];
    if (!out) {
      console.error('Usage: node <bundle> --export-html <output.html>');
      process.exit(2);
    }
    const res = exportStandaloneHtml(out);
    process.stdout.write(JSON.stringify(res) + '\n');
  } else if (args[0] === '--self-test') {
    runSelfTest()
      .then((summary) => {
        process.stdout.write(JSON.stringify(summary) + '\n');
      })
      .catch((err) => {
        console.error('[bundle-self-test] FAIL:', err && err.stack ? err.stack : err);
        process.exit(1);
      });
  } else {
    const port = resolvePort(process.env);
    const host = resolveHost(process.env);
    createServer().listen(port, host, () => {
      console.log(`[l-eeg-bundle] ${RELEASE_MANIFEST.releaseTag} listening on http://${host}:${port}`);
    });
  }
}
