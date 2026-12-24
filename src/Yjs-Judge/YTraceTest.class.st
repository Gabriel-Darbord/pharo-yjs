"
I write real texts again, key by key, and compare the result with the one of Yjs.

`node judge/traces.mjs download` brings the recordings. `YJS_TRACES` names their folder, and without it my tests are skipped. `YJS_TRACES_NAMES` says which ones to run, with spaces between them: all of them take some minutes.

"
Class {
	#name : 'YTraceTest',
	#superclass : 'TestCase',
	#instVars : [
		'folder'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'private' }
YTraceTest >> check: aString against: aDictionary [
	"The text is the one of the recording, and the bytes are those of Yjs in both versions."

	| trace |
	trace := YTrace fromFile: folder / (aString , '.json.gz').
	trace run.
	self assert: trace text equals: trace endContent.
	self assert: (self digestOf: trace document asUpdate) equals: (aDictionary at: 'sha256').
	self assert: (self digestOf: trace document asUpdateV2) equals: (aDictionary at: 'sha256V2')
]

{ #category : 'accessing' }
YTraceTest >> defaultTimeLimit [

	^ 1 hour
]

{ #category : 'private' }
YTraceTest >> digestOf: aByteArray [

	^ (SHA256 hashMessage: aByteArray) hex
]

{ #category : 'private' }
YTraceTest >> results [
	"Answer what `judge/traces.mjs` wrote about Yjs, by the name of the recording."

	^ (YJsonReader valueFrom: (folder parent / 'traces.json') contents) at: 'traces'
]

{ #category : 'running' }
YTraceTest >> setUp [

	super setUp.
	folder := (OSEnvironment current at: 'YJS_TRACES' ifAbsent: [ self skip: 'YJS_TRACES is not set' ]) asFileReference
]

{ #category : 'tests' }
YTraceTest >> testTraces [

	| results |
	results := self results.
	(OSEnvironment current at: 'YJS_TRACES_NAMES' ifAbsent: [ ' ' join: results keys ]) substrings do: [ :name |
		self check: name against: (results at: name) ]
]
