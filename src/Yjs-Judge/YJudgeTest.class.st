"
I run random programs beside the unmodified Yjs, which answers at a port of this computer.

Start it with `node judge/judge.mjs 45017`, and give the port in the environment variable `YJS_JUDGE_PORT`. Without it my tests are skipped. `YJS_JUDGE_PROGRAMS` says how many programs run, and `YJS_JUDGE_SEED` where they begin.
"
Class {
	#name : 'YJudgeTest',
	#superclass : 'TestCase',
	#instVars : [
		'judge'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'accessing' }
YJudgeTest >> defaultTimeLimit [
	"The programs are many, and their number is given from outside."

	^ 2 hours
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
	judge := YJudge port: (self setting: 'YJS_JUDGE_PORT' ifAbsent: [ self skip: 'YJS_JUDGE_PORT is not set' ])
]

{ #category : 'private' }
YJudgeTest >> setting: aString ifAbsent: aBlock [
	"Answer the number in an environment variable."

	^ (OSEnvironment current at: aString ifAbsent: [ ^ aBlock value ]) asInteger
]

{ #category : 'running' }
YJudgeTest >> tearDown [

	judge ifNotNil: [ judge close ].
	super tearDown
]

{ #category : 'tests' }
YJudgeTest >> testChangedTextIsCaught [

	self assert: (self timesCaught: #changedText) > 80
]

{ #category : 'tests' }
YJudgeTest >> testLostUpdateIsCaught [
	"A program that loses its last updates does not always lose something that shows."

	self assert: (self timesCaught: #lostUpdate) > 80
]

{ #category : 'tests' }
YJudgeTest >> testPrograms [
	"The seeds of the programs that made a difference are in the message of the failure."

	| seeds |
	seeds := self seeds.
	self assertEmpty: (YJudgeProgram runFrom: seeds first to: seeds last on: judge)
]

{ #category : 'private' }
YJudgeTest >> timesCaught: aSymbol [
	"Answer how many of a hundred programs that go wrong in this way end in a difference."

	^ (1 to: 100) count: [ :seed |
			  [
				  (YJudgeProgram seed: seed on: judge)
					  fault: aSymbol;
					  run.
				  false ]
				  on: YJudgeDifference
				  do: [ true ] ]
]
