# test-runner

Use this package when your tests need more than plain assertions: snapshots kept in files or inline in the test source, timed benchmarks checked against stored baselines, or a check that an algorithm grows no faster than a given complexity class.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/test-runner", branch: "main")`
- `.product(name: "Test Runner", package: "test-runner")`
- `.product(name: "Test Runner Dependency", package: "test-runner")`
- `.product(name: "Test Runner Inline Snapshot", package: "test-runner")`
- `.product(name: "Test Runner Apple Testing Bridge", package: "test-runner")`
- `.product(name: "Test Runner Test Support", package: "test-runner")`

## Products

- `Test Runner` (library)
- `Test Runner Dependency` (library)
- `Test Runner Inline Snapshot` (library)
- `Test Runner Apple Testing Bridge` (library)
- `Test Runner Test Support` (library)

## Traits

- `SwiftSyntax`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Test_Runner

- `Test.Baseline` (enum)
- `Test.Baseline.Recording` (enum)
- `Test.Baseline.Storage` (enum)
- `Test.Baseline.Storage.Error` (enum)
- `Test.Benchmark.Measurement.Coder` (struct)
- `Test.Body` (struct)
- `Test.Body.Error` (enum)
- `Test.Box` (typealias)
- `Test.Comparison` (struct)
- `Test.Complexity` (enum)
- `Test.Complexity.Baseline` (struct)
- `Test.Complexity.Baseline.Coder` (struct)
- `Test.Complexity.Baseline.Comparison` (struct)
- `Test.Complexity.Confidence` (enum)
- `Test.Complexity.Diagnostic` (struct)
- `Test.Complexity.Diagnostic.Output` (enum)
- `Test.Complexity.Policy` (struct)
- `Test.Complexity.Reason` (enum)
- `Test.Complexity.Result` (struct)
- `Test.Diagnostic` (struct)
- `Test.Diagnostic.Collector` (class)
- `Test.Diagnostic.Name` (struct)
- `Test.Environment` (struct)
- `Test.Environment.Coder` (struct)
- `Test.Environment.Features` (struct)
- `Test.Environment.Optimization` (struct)
- `Test.Environment.Processors` (struct)
- `Test.Environment.Version` (struct)
- `Test.Error` (enum)
- `Test.Exclusion` (enum)
- `Test.Exclusion.Controller` (class)
- `Test.Git` (struct)
- `Test.History` (enum)
- `Test.History.Analysis` (struct)
- `Test.History.Record` (struct)
- `Test.History.Record.Coder` (struct)
- `Test.History.Storage` (enum)
- `Test.History.Storage.Error` (enum)
- `Test.Plan` (struct)
- `Test.Plan.Entry` (struct)
- `Test.Plan.Node` (struct)
- `Test.Plan.Registry` (struct)
- `Test.Reporter` (struct)
- `Test.Reporter.Sink` (struct)
- `Test.Reporter.Sink.Implementation` (protocol)
- `Test.Reporter.Sink.Sender` (struct)
- `Test.Requirement` (enum)
- `Test.Requirement.Failed` (struct)
- `Test.Runner` (struct)
- `Test.Runner.Concurrency` (enum)
- `Test.Runner.Error` (typealias)
- `Test.Runner.Result` (struct)
- `Test.Snapshot.Storage` (enum)
- `Test.Snapshot.Storage.Error` (enum)
- `Test.Suite` (enum)
- `Test.Suite.Registration` (struct)
- `Test.Trait.Bug` (struct)
- `Test.Trait.Collection` (struct)
- `Test.Trait.Collection.Modifier` (struct)
- `Test.Trait.Enabled` (struct)
- `Test.Trait.Exclusive` (struct)
- `Test.Trait.Scope` (enum)
- `Test.Trait.Scope.Provider` (struct)
- `Test.Trait.Scope.Provider.Error` (enum)
- `Test.Trait.Snapshot` (struct)
- `Test.Trait.Tags` (typealias)

### Test_Runner_Apple_Testing_Bridge

- `Test.Snapshot.Recording.Trait` (struct)

### Test_Runner_Dependency

- `Test.Attachment.Key` (enum)
- `Test.Expectation.Collector` (class)
- `Test.Expectation.Collector.Key` (enum)
- `Test.Snapshot.Configuration` (struct)
- `Test.Snapshot.Configuration.Key` (enum)

### Test_Runner_Inline_Snapshot

- `Test.Snapshot.Inline.Rewriter` (enum)
- `Test.Snapshot.Inline.Rewriter.Error` (enum)
- `Test.Snapshot.Inline.State` (class)
- `Test.Snapshot.Inline.State.Entry` (struct)
