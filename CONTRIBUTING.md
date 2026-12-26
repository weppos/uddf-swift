# Contributing to UDDF Swift

Thank you for your interest in contributing to UDDF Swift!

## Development Workflow

1. Fork and clone the repository
2. Open Package.swift in Xcode or use Swift Package Manager
3. Create a branch: `git checkout -b feature/your-feature`
4. Make your changes
5. Run tests: `swift test`
6. Build: `swift build`
7. Commit your changes
8. Push and create a pull request

## Commit Messages

- Write the subject line in the imperative and capitalize it. Do not add a trailing period.
- Keep the subject line short. About 50 characters is a good target.
- Add a body when the change needs context. Explain why you make the change.
- Reference a related issue in the body.

## Project Structure

```
Sources/UDDF/
├── Core/           # Units (Depth, Temperature, etc.), DateTime, Identifiers
├── Errors/         # Error types
├── Models/         # Swift structs/types for UDDF sections
├── Parser/         # XML parsing and writing (XMLCoder-based)
└── Validation/     # Document validation
Tests/UDDFTests/
├── CoreTests/            # Core unit tests (units, identifiers, datetime, references)
├── IntegrationTests/     # High-level fixture tests
├── ModelTests/           # Model unit tests (enums, value types, etc.)
├── ParserTests/          # XML parsing tests (one file per section)
├── SerializationTests/   # Round-trip serialization tests (one file per section)
├── ValidationTests/      # Validation tests
├── WriterTests/          # XML writing tests (one file per section)
└── Fixtures/             # Test fixtures organized by UDDF section
```

## Testing

### Running Tests

```bash
swift test                          # Run all tests
swift test --filter ValidationTests # Run specific test suite
swift test --parallel              # Run tests in parallel
```

### Writing Tests

Tests are organized by UDDF section with consistent naming:

- **CoreTests/`<Type>`Tests.swift** - Core type unit tests (units, datetime, identifiers, references)
- **ModelTests/`<Section>`Tests.swift** - Model/enum unit tests (initialization, enum values)
- **ParserTests/`<Section>`ParserTests.swift** - XML parsing tests (minimal + complete)
- **SerializationTests/`<Section>`SerializationTests.swift** - Round-trip serialization tests
- **WriterTests/`<Section>`WriterTests.swift** - XML writing tests
- **IntegrationTests/** - High-level fixture tests
- **Fixtures/** - Real-world UDDF files for testing (see [Tests/AGENTS.md](Tests/AGENTS.md))

Each parser test file should include:

- `testParseMinimal()` - Minimal valid section with required elements only
- `testParseComplete()` - Complete section with all optional elements

### Real-World Integration Testing

When encountering UDDF files from dive computers that don't work:

1. Add fixture to test bundle
2. Write focused test verifying parsing and validation
3. Document the spec deviation in test comments

Example:

```swift
func testOceanicMissingGeneratorName() throws {
    let data = try loadFixture("oceanic-missing-generator-name.uddf")
    let document = try UDDFSerialization.parse(data)

    XCTAssertNotNil(document.generator.manufacturer)

    let result = UDDFSerialization.validate(document)
    XCTAssertTrue(result.isValid)
    XCTAssertTrue(result.hasWarnings)
}
```

## Pull Request Process

1. Update documentation for API changes
2. Add tests for new features or bug fixes
3. Ensure all tests pass: `swift test`
4. Provide clear PR description with context
5. Reference related issues if applicable

## Code Style

- Follow Swift API Design Guidelines
- Use SwiftLint configuration if present
- Add documentation comments for public APIs
- Follow existing naming conventions:
  - Types: PascalCase
  - Methods/Properties: camelCase
  - Constants: camelCase (not UPPER_SNAKE_CASE)
  - Use descriptive names

### Swift-Specific Guidelines

- Uses **XMLCoder** for XML encoding/decoding
- Use value types (struct) where appropriate
- Codable conformance for serialization
- Leverage Swift's type system and optionals for missing/optional fields
- Use `try`/`throws` for error handling
- Protocol-oriented design where appropriate
- Prefer immutability when possible
- Use guard for early returns

### Documentation

- Add documentation comments (`///`) for public APIs
- Add `// MARK:` sections for organization
- Include code examples in documentation
- Update README.md for user-facing changes
- Keep inline comments minimal - prefer self-documenting code

## Questions?

Open an issue for questions, feature discussions, or bug reports.

Thank you for contributing! 🎉
