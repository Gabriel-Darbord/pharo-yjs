"
I run random programs beside the unmodified Yjs, which answers at a port of this computer.

Start it with `node judge/judge.mjs 45017`, and give the port in the environment variable `YJS_JUDGE_PORT`. Without it my tests are skipped. More variables:

- `YJS_JUDGE_PROGRAMS` says how many programs run, and `YJS_JUDGE_SEED` where they begin.
- `YJS_JUDGE_SECONDS` says how long the copies type together through a server.
- `YJS_JUDGE_CLIENTS` says how many clients use the server in the test of a crowd.
"
Class {
	#name : 'YJudgeTest',
	#superclass : 'TestCase',
	#instVars : [
		'judge',
		'judges'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'private' }
YJudgeTest >> checkSessionThrough: aString [
	"Two copies in this image and two in Node type at the same time, each pair in a session of its own."

	| duration name states |
	duration := (self setting: 'YJS_JUDGE_SECONDS' ifAbsent: [ 5 ]) seconds.
	name := 'session' , YDocument newClientId printString.
	states := self valuesInParallel: ((1 to: 2) collect: [ :seed |
				           [
					           (YJudgeSession
						            url: aString
						            name: name
						            seed: seed
						            on: self newJudge)
						           writers: 4;
						           runFor: duration ] ]).
	self assert: states first equals: states second
]

{ #category : 'accessing' }
YJudgeTest >> defaultTimeLimit [
	"The programs are many, and their number is given from outside."

	^ 2 hours
]

{ #category : 'private' }
YJudgeTest >> memoryIn: aDictionary at: aString [
	"Answer how much more memory the server needed then than before the crowd came."

	^ ((aDictionary at: aString) at: 'memory') - ((aDictionary at: 'before') at: 'memory')
]

{ #category : 'private' }
YJudgeTest >> newJudge [
	"Answer a connection to the judge that is closed after the test."

	^ judges add: (YJudge port: (self setting: 'YJS_JUDGE_PORT' ifAbsent: [ self skip: 'YJS_JUDGE_PORT is not set' ]))
]

{ #category : 'private' }
YJudgeTest >> seeds [

	| first |
	first := self setting: 'YJS_JUDGE_SEED' ifAbsent: [ 1 ].
	^ first to: first + (self setting: 'YJS_JUDGE_PROGRAMS' ifAbsent: [ 200 ]) - 1
]

{ #category : 'running' }
YJudgeTest >> setUp [

	super setUp.
	judges := OrderedCollection new.
	judge := self newJudge
]

{ #category : 'private' }
YJudgeTest >> setting: aString ifAbsent: aBlock [
	"Answer the number in an environment variable."

	^ (OSEnvironment current at: aString ifAbsent: [ ^ aBlock value ]) asInteger
]

{ #category : 'running' }
YJudgeTest >> tearDown [

	judges do: [ :each | each close ].
	super tearDown
]

{ #category : 'tests' }
YJudgeTest >> testAuthorsPrograms [
	"Yjs itself fails in a few programs, see judge/authors.mjs. The others must have something to compare. The text can lose the traces of one of several people who set the same formatting offline, and those of two who met, but seldom."

	| seeds differences failed compared checked missed unwanted |
	seeds := self seeds.
	differences := OrderedCollection new.
	failed := compared := checked := missed := unwanted := 0.
	seeds do: [ :seed |
			| program |
			program := YJudgeAuthorsProgram seed: seed on: judge.
			program difference ifNotNil: [ :text | differences add: seed -> text ].
			program hasFailedInYjs ifTrue: [ failed := failed + 1 ].
			compared := compared + program numberOfComparisons.
			checked := checked + program formattingLog numberOfChecks.
			missed := missed + program formattingLog numberOfMissed.
			program formattingLog numberOfUnwanted > 0 ifTrue: [ unwanted := unwanted + 1 ] ].
	self assertEmpty: differences.
	self assert: failed * 20 <= seeds size.
	self assert: compared > seeds size.
	self assert: checked > seeds size.
	self assert: missed * 100 <= checked.
	self assert: unwanted * 100 <= seeds size
]

{ #category : 'tests' }
YJudgeTest >> testChangedTextIsCaught [

	self assert: (self timesCaught: #changedText) > 80
]

{ #category : 'tests' }
YJudgeTest >> testCopiesThatStayDifferentInYjs [
	"In this program an undo of Yjs brings back a text, and not every copy has it in the same order. See docs/convergence.md."

	| program |
	program := YJudgeProgram seed: 404568 on: judge.
	self should: [ program run ] raise: YJudgeDivergence.
	self assert: program isApartInYjs.
	self assertEmpty: (YJudgeProgram runFrom: 404568 to: 404568 on: judge).
	self deny: (YJudgeProgram seed: 1 on: judge) isApartInYjs
]

{ #category : 'tests' }
YJudgeTest >> testCrowdThroughTheServerOfPharo [
	"Many clients come, type, sleep, break off and leave, see judge/crowd.mjs. All that they wrote is kept, and nothing else of them stays."

	| folder server errors clients command result |
	folder := (FileReference newTempFilePrefix: 'crowd-' suffix: '') ensureCreateDirectory.
	errors := OrderedCollection new.
	server := (YServer on: 0)
		          folder: folder;
		          pages: YServerCounts new;
		          whenErrorDo: [ :error | errors add: error description ];
		          start.
	clients := self setting: 'YJS_JUDGE_CLIENTS' ifAbsent: [ 100 ].
	command := {
		           ('do' -> 'crowd').
		           ('url' -> server url).
		           ('clients' -> clients).
		           ('documents' -> (clients / 10) ceiling).
		           ('seconds' -> (self setting: 'YJS_JUDGE_SECONDS' ifAbsent: [ 5 ])) } asDictionary.
	result := [ judge call: command ] ensure: [
			          server stop.
			          folder ensureDeleteAll ].
	self assertEmpty: errors.
	self assert: ((result at: 'happened') at: 'refused') equals: 0.
	self assert: (result at: 'isKept').
	self assert: (result at: 'isBack').
	self assert: (self memoryIn: result at: 'after') * 4 < (self memoryIn: result at: 'crowded')
]

{ #category : 'tests' }
YJudgeTest >> testDeletionBlamedOnTheWriterIsCaught [
	"Often a text is removed by who wrote it, and then the answer is right."

	self assert: (self timesCaught: #writerBlamed in: YJudgeAuthorsProgram) > 20
]

{ #category : 'tests' }
YJudgeTest >> testDeletionRecordedTwiceIsCaught [

	self assert: (self timesCaught: #recordedTwice in: YJudgeAuthorsProgram) > 60
]

{ #category : 'tests' }
YJudgeTest >> testDeletionShiftedBehindAnEmojiIsCaught [
	"It shows only where such a character is, and where the neighbour was removed by somebody else."

	self assert: (self timesCaught: #shiftedRange in: YJudgeAuthorsProgram) > 15
]

{ #category : 'tests' }
YJudgeTest >> testFormattingBlamedOnTheLastMarkIsCaught [
	"It shows only where somebody formats inside the new formatting of somebody else, so it takes more programs."

	self assert: (self timesCaught: #lastMarkBlamed in: YJudgeAuthorsProgram of: 300) > 3
]

{ #category : 'tests' }
YJudgeTest >> testLostUpdateIsCaught [
	"A program that loses its last updates does not always lose something that shows."

	self assert: (self timesCaught: #lostUpdate) > 80
]

{ #category : 'tests' }
YJudgeTest >> testMergeOfGarbageAndItems [
	"This program merges updates where one has garbage and another one items at the same clock. Which of them is taken depends on how JavaScript sorts, see docs/checks.md."

	self assertEmpty: (YJudgeProgram runFrom: 8017809 to: 8017809 on: judge)
]

{ #category : 'tests' }
YJudgeTest >> testPrograms [
	"The seeds of the programs that made a difference are in the message of the failure."

	| seeds |
	seeds := self seeds.
	self assertEmpty: (YJudgeProgram runFrom: seeds first to: seeds last on: judge)
]

{ #category : 'tests' }
YJudgeTest >> testSessionThroughTheServerOfPharo [

	| server errors |
	errors := OrderedCollection new.
	server := (YServer on: 0)
		          whenErrorDo: [ :error | errors add: error description ];
		          start.
	[ self checkSessionThrough: server url ] ensure: [ server stop ].
	self assertEmpty: errors
]

{ #category : 'tests' }
YJudgeTest >> testSessionThroughTheServerOfYjs [

	self checkSessionThrough: 'ws://127.0.0.1:' , (judge call: { ('do' -> 'serve') } asDictionary) printString
]

{ #category : 'tests' }
YJudgeTest >> testValueThatNobodyChoseIsCaught [
	"It needs two people whose ranges meet offline, so only a few programs have one."

	self assert: (self timesUnwanted: #nobodyForgotten) > (self timesUnwanted: nil)
]

{ #category : 'private' }
YJudgeTest >> timesCaught: aSymbol [

	^ self timesCaught: aSymbol in: YJudgeProgram
]

{ #category : 'private' }
YJudgeTest >> timesCaught: aSymbol in: aProgramClass [
	"Answer how many of a hundred programs that go wrong in this way end in a difference."

	^ self timesCaught: aSymbol in: aProgramClass of: 100
]

{ #category : 'private' }
YJudgeTest >> timesCaught: aSymbol in: aProgramClass of: anInteger [

	^ (1 to: anInteger) count: [ :seed |
			  | program |
			  program := aProgramClass seed: seed on: judge.
			  program fault: aSymbol.
			  program difference isNotNil ]
]

{ #category : 'private' }
YJudgeTest >> timesUnwanted: aSymbol [
	"Answer in how many programs a comparison that goes wrong in this way names somebody for a formatting that nobody chose."

	^ (1 to: 120) count: [ :seed |
			  | program |
			  program := YJudgeAuthorsProgram seed: seed on: judge.
			  program fault: aSymbol.
			  program difference.
			  program formattingLog numberOfUnwanted > 0 ]
]

{ #category : 'private' }
YJudgeTest >> valuesInParallel: aCollection [
	"Answer the values of the blocks, each run in a process of its own. An error in one is an error here."

	| results failures ended |
	results := Array new: aCollection size.
	failures := OrderedCollection new.
	ended := Semaphore new.
	aCollection withIndexDo: [ :block :index |
			[
				[ results at: index put: block value ]
					on: Error
					do: [ :error | failures add: error freeze ].
				ended signal ] forkAt: Processor userBackgroundPriority ].
	aCollection size timesRepeat: [ ended wait ].
	self assertEmpty: failures.
	^ results
]
