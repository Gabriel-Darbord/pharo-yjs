"
I am the recording of how somebody wrote a real text, or several people at the same time, one key after the other. I write it again in documents of this library, and it must become the text that the recording ends with, and the bytes that Yjs writes for it.

`judge/traces.mjs` in the repository brings the recordings, does the same with Yjs, and writes what came out of it in `judge/traces.json`. Change both together.

```
(YTrace fromFile: 'judge/traces/rustcode.json.gz' asFileReference) measure
```

The recordings are the editing traces of Joseph Gentle, Martin Kleppmann and Vadim Dalecky: https://github.com/josephg/editing-traces

"
Class {
	#name : 'YTrace',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'startContent',
		'endContent',
		'agentCount',
		'transactions',
		'document'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YTrace class >> fromFile: aFileReference [
	"Read a recording as it is in the repository of the traces, packed with gzip."

	| json |
	json := aFileReference binaryReadStreamDo: [ :stream | (GZipReadStream on: stream upToEnd) upToEnd asByteArray ].
	^ self new setTrace: (YJsonReader valueFrom: json utf8Decoded)
]

{ #category : 'accessing' }
YTrace >> document [
	"Answer the document that I wrote."

	^ document
]

{ #category : 'accessing' }
YTrace >> endContent [
	"Answer the text that the recording ends with."

	^ endContent
]

{ #category : 'accessing' }
YTrace >> isConcurrent [

	^ kind = #concurrent
]

{ #category : 'measuring' }
YTrace >> measure [
	"Answer milliseconds: how long it takes to write the text, to write the update of the document, and to read it again. The memory is the one of a second document beside the first, in bytes."

	| edit first before memory update write read |
	edit := [ first := self run ] timeToRun.
	before := self usedMemory.
	self run.
	memory := self usedMemory - before.
	write := [ update := first asUpdate ] timeToRun.
	read := [ YDocument fromUpdate: update ] timeToRun.
	^ OrderedDictionary new
		  at: 'edit' put: edit asMilliSeconds;
		  at: 'write' put: write asMilliSeconds;
		  at: 'read' put: read asMilliSeconds;
		  at: 'memory' put: memory;
		  yourself
]

{ #category : 'running' }
YTrace >> run [
	"Write it all, and answer the document."

	^ document := self isConcurrent
		              ifTrue: [ self runConcurrent ]
		              ifFalse: [ self runSequential ]
]

{ #category : 'running' }
YTrace >> runConcurrent [

	| copies updates |
	updates := Array new: transactions size.
	copies := (1 to: agentCount) collect: [ :client | YTraceCopy client: client transactions: transactions updates: updates ].
	transactions withIndexDo: [ :each :index | (copies at: (each at: 'agent') + 1) write: index ].
	copies do: [ :each | each bring: (1 to: transactions size) ].
	^ copies first document
]

{ #category : 'running' }
YTrace >> runSequential [

	| result text |
	result := YDocument new clientId: 1.
	text := result getText: 'text'.
	startContent ifNotEmpty: [ text insert: startContent at: 1 ].
	transactions do: [ :each | text applyPatches: (each at: 'patches') ].
	^ result
]

{ #category : 'initialization' }
YTrace >> setTrace: aDictionary [

	kind := (aDictionary at: 'kind' ifAbsent: [ 'sequential' ]) asSymbol.
	startContent := aDictionary at: 'startContent' ifAbsent: [ '' ].
	endContent := aDictionary at: 'endContent'.
	agentCount := aDictionary at: 'numAgents' ifAbsent: [ 1 ].
	transactions := aDictionary at: 'txns'
]

{ #category : 'accessing' }
YTrace >> text [
	"Answer the text that I wrote."

	^ (document getText: 'text') string
]

{ #category : 'measuring' }
YTrace >> usedMemory [

	3 timesRepeat: [ Smalltalk garbageCollect ].
	^ Smalltalk vm oldSpace - Smalltalk vm freeOldSpaceSize
]
