# Changelog

All notable changes to the Ingredients Analyzer application will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Complete implementation of Strategic Improvement Plan (Phases 1-4)
- User correction system for nutrition data
- Advanced AI prompting with Chain-of-Thought reasoning
- Comprehensive backend validation and retry mechanisms
- Modern interactive UI with hierarchical nutrition display

## [1.1.0] - 2025-01-08

### Added - Phase 1: Foundational Accuracy

- **Enhanced AI Prompting**: Implemented Chain-of-Thought reasoning in AI prompts
  - Added ASCII visual table guide for nutrition extraction
  - Dual column extraction (per 100g AND per serving)
  - Structured reasoning output with confidence scoring
- **Backend Validation**: Comprehensive nutrition data validation
  - Sanity checks for logical inconsistencies (e.g., Saturated Fat > Total Fat)
  - Reasonable calorie range validation
  - Duplicate nutrient detection
- **Confidence Scoring**: Added confidence scores (0.0-1.0) for each nutrient
  - Updated data models to include confidence field
  - Backend reasoning validation and warning system

### Added - Phase 2: UI/UX Renaissance

- **Hierarchical Nutrition Display**: Replaced simple ListView with ExpansionPanelList
  - Expandable nutrition groups with visual hierarchy
  - Visual connectors for parent-child nutrient relationships
  - Improved styling and layout
- **Per Serving vs Per 100g Toggle**: Dynamic view switching
  - CupertinoSlidingSegmentedControl for smooth transitions
  - State management through AnalysisProvider
  - Automatic fallback to available data
- **Confidence Indicators**: Visual confidence feedback system
  - Color-coded confidence dots (green ≥90%, yellow 70-89%, red <70%)
  - Tooltips showing exact confidence percentages
  - Low confidence warnings and alerts

### Added - Phase 3: The Feedback Loop

- **Editable Analysis UI**: User correction system
  - Edit button transforms nutrition display into editable form
  - TextFormField widgets for direct value editing
  - Save/Cancel buttons with user feedback
- **Correction State Management**: Enhanced AnalysisProvider
  - Edit mode state tracking
  - Real-time nutrient amount updates
  - Local analysis updates with corrected data
- **Database Correction Storage**: Analysis corrections table
  - Supabase migration for `analysis_corrections` table
  - Row Level Security policies for user data protection
  - Original vs corrected data logging for model improvement
- **Complete Correction Workflow**: End-to-end user correction flow
  - Immediate UI updates with corrected values
  - Database persistence of corrections
  - Success/error feedback messages

### Added - Phase 4: Systemic Robustness

- **API Retry Mechanism**: Automatic retry with exponential backoff
  - Retry package integration with configurable options
  - Smart retry logic for network and server errors
  - Separate image preparation from API calls for efficiency
- **Error Classification**: Intelligent error handling
  - Retry on network errors (SocketException)
  - Retry on server errors (5xx HTTP codes)
  - Retry on timeout errors
  - No retry on client errors (4xx) or parsing errors
- **Enhanced Logging**: Comprehensive error and retry logging
  - Detailed retry attempt logging
  - Error classification logging
  - Performance monitoring for retry operations

### Changed

- **Data Models**: Updated health_analysis.dart with confidence fields
- **API Service**: Refactored for better error handling and retry logic
- **Results Screen**: Complete redesign with interactive elements
- **Analysis Provider**: Enhanced state management for edit mode
- **Database Service**: Added correction storage capabilities

### Technical Improvements

- **Build Process**: Regenerated model files with build_runner
- **Dependencies**: Added retry package for robust API calls
- **Migration**: Created database schema for user corrections
- **Architecture**: Improved separation of concerns in API service

### Performance

- **Image Processing**: Optimized image compression outside retry loop
- **State Management**: Efficient edit mode state handling
- **Database**: Indexed analysis_corrections table for performance
- **Network**: Intelligent retry reduces user-perceived failures

### Security

- **Row Level Security**: Implemented RLS for analysis_corrections table
- **User Data Protection**: Proper authentication checks for all operations
- **Data Validation**: Backend validation prevents malicious data injection

### Bug Fixes

- **Network Connectivity**: Resolved IP address configuration issues
- **Backend Syntax**: Fixed unescaped backticks in prompts.js
- **State Management**: Proper edit mode cleanup on analysis changes
- **UI Responsiveness**: Improved error handling and user feedback

## [1.0.0] - 2024-12-XX

### Added

- Initial release of Ingredients Analyzer
- Basic nutrition analysis functionality
- Supabase authentication and database integration
- Camera integration for image capture
- Basic UI with tabs for different analysis views
- Subscription system with scan limits
- History and favorites functionality

---

## Strategic Improvement Plan Status

✅ **Phase 1: Foundational Accuracy** - COMPLETED

- Enhanced AI prompting with Chain-of-Thought reasoning
- Backend validation and sanity checks
- Confidence scoring system

✅ **Phase 2: UI/UX Renaissance** - COMPLETED

- Hierarchical nutrition display with expandable panels
- Per serving vs per 100g toggle functionality
- Visual confidence indicators

✅ **Phase 3: The Feedback Loop** - COMPLETED

- User correction system with editable nutrition values
- Database storage for corrections and model improvement
- Complete correction workflow with user feedback

✅ **Phase 4: Systemic Robustness** - COMPLETED

- API retry mechanism with exponential backoff
- Intelligent error classification and handling
- Comprehensive changelog documentation

## Next Steps

Future enhancements may include:

- Advanced analytics dashboard for correction data
- Machine learning model retraining pipeline
- Enhanced image recognition capabilities
- Additional nutrition databases integration
- Performance monitoring and optimization
