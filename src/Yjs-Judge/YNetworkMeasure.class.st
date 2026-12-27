"
I measure what the network costs: a YServer and its clients, all in this image, talk over real connections.

```
YNetworkMeasure new measure
```

Each number is the median of several. The virtual machine has a small table for what the sockets wait for, so make room before you measure the memory of many connections:

```
Smalltalk vm maxExternalSemaphoresSilently: 8192
```

"
Class {
	#name : 'YNetworkMeasure',
	#superclass : 'Object',
	#instVars : [
		'server',
		'clients',
		'arrived',
		'random'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'private' }
YNetworkMeasure >> connectClientFor: aString [

	^ (self newClientFor: aString)
		  connect;
		  waitUntilSynced;
		  yourself
]

{ #category : 'accessing' }
YNetworkMeasure >> documents [
	"Answer documents of four megabytes: one text in one piece, one that was written in many pieces, and bytes that cannot be compressed, as those of a picture."

	| size whole pieces bytes |
	size := 4000000.
	whole := YDocument new.
	(whole getText: 'text') add: (self wordsOfSize: size).
	pieces := YDocument new.
	pieces transact: [
			| list |
			list := pieces getArray: 'list'.
			1 to: size // 100 do: [ :index | list insertAll: { (self wordsOfSize: 90) } at: (random below: list size + 1) + 1 ] ].
	bytes := YDocument new.
	(bytes getMap: 'map') at: 'picture' put: ((1 to: size) collect: [ :index | random below: 256 ] as: ByteArray).
	^ OrderedDictionary new
		  at: 'a text in one piece' put: whole;
		  at: 'a list in many pieces' put: pieces;
		  at: 'a picture' put: bytes;
		  yourself
]

{ #category : 'initialization' }
YNetworkMeasure >> initialize [

	super initialize.
	clients := OrderedCollection new.
	arrived := Semaphore new.
	random := YJudgeRandom seed: 1
]

{ #category : 'measuring' }
YNetworkMeasure >> measure [
	"Answer a dictionary: times in milliseconds, and memory in bytes. Each number is the median of several."

	| result |
	result := OrderedDictionary new.
	result
		at: 'memory of 200 silent connections' put: (self memoryOfConnections: 200 saying: '' times: 3);
		at: 'memory of 200 connections that spoke' put: (self memoryOfConnections: 200 saying: (self wordsOfSize: 2000) times: 3);
		at: 'a small change reaches ten others' put: (self millisecondsToReach: 10 times: 500).
	self documents keysAndValuesDo: [ :name :document | result at: 'open ' , name put: (self millisecondsToOpen: document times: 5) ].
	^ result
]

{ #category : 'private' }
YNetworkMeasure >> medianOf: aCollection [

	^ aCollection asSortedCollection asArray at: aCollection size + 1 // 2
]

{ #category : 'private' }
YNetworkMeasure >> memoryOfConnections: anInteger saying: aString [
	"A connection that has ended keeps its objects for three seconds more, so wait until those of an earlier round are gone."

	4 seconds wait.
	^ self serveDuring: [
			  | before |
			  before := self usedMemory.
			  1 to: anInteger do: [ :index |
					  | client name |
					  name := 'notes ' , index printString.
					  client := self connectClientFor: name.
					  self say: aString in: client document andIn: (server documentNamed: name) ].
			  1 second wait.
			  self usedMemory - before ]
]

{ #category : 'measuring' }
YNetworkMeasure >> memoryOfConnections: anInteger saying: aString times: times [
	"Answer the memory of both ends of so many connections. Each one has a document of its own, where the server says something and the client the same. The documents count too.
	The first round does not count: what is made once and then stays, or goes away because something else took its place, is not the memory of a connection."

	| sizes |
	sizes := (0 to: times) collect: [ :index | self memoryOfConnections: anInteger saying: aString ].
	^ self medianOf: sizes allButFirst
]

{ #category : 'measuring' }
YNetworkMeasure >> millisecondsToOpen: aDocument times: times [
	"A new client connects each time, and has the whole document in the end."

	^ self serveDuring: [
			  (server documentNamed: 'notes') applyUpdate: aDocument asUpdate.
			  self medianOf: ((1 to: times) collect: [ :index |
						   | client start duration |
						   client := self newClientFor: 'notes'.
						   client whenSyncedDo: [ :event | arrived signal ].
						   Smalltalk garbageCollect.
						   start := Time millisecondClockValue.
						   client connect.
						   self waitForArrival.
						   duration := Time millisecondsSince: start.
						   (clients remove: client) release.
						   duration ]) ]
]

{ #category : 'measuring' }
YNetworkMeasure >> millisecondsToReach: anInteger times: times [
	"One client types a letter, and the others wait for it."

	| durations |
	^ self serveDuring: [
			  | writer |
			  writer := self connectClientFor: 'notes'.
			  anInteger timesRepeat: [ (self connectClientFor: 'notes') document whenUpdatedDo: [ :event | arrived signal ] for: self ].
			  durations := (1 to: times) collect: [ :index |
					               | start |
					               start := Time microsecondClockValue.
					               (writer document getText: 'text') add: 'a'.
					               anInteger timesRepeat: [ self waitForArrival ].
					               Time microsecondClockValue - start ].
			  (self medianOf: durations) / 1000.0 ]
]

{ #category : 'private' }
YNetworkMeasure >> newClientFor: aString [

	^ clients add: (YClient document: YDocument new url: server url name: aString)
]

{ #category : 'private' }
YNetworkMeasure >> say: aString in: aDocument andIn: anotherDocument [
	"Wait until each has what the other one says."

	aString ifEmpty: [ ^ self ].
	{
		aDocument.
		anotherDocument } do: [ :each | each whenUpdatedDo: [ :event | arrived signal ] for: self ].
	{
		aDocument.
		anotherDocument } do: [ :each |
			(each getText: 'text') add: aString.
			2 timesRepeat: [ self waitForArrival ] ].
	{
		aDocument.
		anotherDocument } do: [ :each | each stopTelling: self ]
]

{ #category : 'private' }
YNetworkMeasure >> serveDuring: aBlock [

	server := YServer on: 0.
	server start.
	^ aBlock ensure: [
			  clients do: [ :each | each release ].
			  clients removeAll.
			  server stop ]
]

{ #category : 'private' }
YNetworkMeasure >> usedMemory [
	"Answer how many bytes all objects need together. The virtual machine only tells how full its space for old objects is, and new ones are missing there."

	3 timesRepeat: [ Smalltalk garbageCollect ].
	^ SystemNavigation default allObjects inject: 0 into: [ :sum :each | sum + each sizeInMemory ]
]

{ #category : 'private' }
YNetworkMeasure >> waitForArrival [

	(arrived waitTimeoutSeconds: 60) ifTrue: [ self error: 'It did not arrive in time' ]
]

{ #category : 'private' }
YNetworkMeasure >> wordsOfSize: anInteger [

	^ String new: anInteger streamContents: [ :stream |
			  [ stream position < anInteger ] whileTrue: [
					  1 to: 2 + (random below: 8) do: [ :index | stream nextPut: (random oneOf: 'etaoinshrdlucmfwygpbvkxqjz') ].
					  stream space ] ]
]
