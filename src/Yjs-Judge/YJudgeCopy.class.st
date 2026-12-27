"
I am one copy of a document in Pharo, which does what a YJudgeProgram says. `Copy` in `judge/copy.mjs` does the same with Yjs: change both together.
"
Class {
	#name : 'YJudgeCopy',
	#superclass : 'Object',
	#instVars : [
		'document',
		'roots',
		'updates',
		'events',
		'snapshots',
		'manager',
		'client'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YJudgeCopy class >> client: anInteger gc: aBoolean [

	^ self new setClient: anInteger gc: aBoolean
]

{ #category : 'commands' }
YJudgeCopy >> apply: aDictionary [

	| bytes |
	bytes := (aDictionary at: 'update') base64Decoded.
	^ self noting: [
			  (aDictionary at: 'version') = 1
				  ifTrue: [ document applyUpdate: bytes origin: 'remote' ]
				  ifFalse: [ document applyUpdateV2: bytes origin: 'remote' ] ]
]

{ #category : 'private' }
YJudgeCopy >> base64: aByteArray [

	^ aByteArray base64Encoded reject: [ :each | each isSeparator ]
]

{ #category : 'commands' }
YJudgeCopy >> change: aDictionary [

	^ self noting: [
			  document
				  transact: [ (aDictionary at: 'operations') do: [ :each | self perform: each on: (self target: (each at: 'path')) ] ]
				  origin: (aDictionary at: 'origin') ]
]

{ #category : 'targets' }
YJudgeCopy >> childrenOf: aType [
	"Answer the shared types right inside of aType: those of its list, then those of its keys in order."

	| all |
	all := OrderedCollection new.
	(aType isKindOf: YText)
		ifTrue: [ all addAll: (aType asDelta operations collect: [ :each | each content ]) ]
		ifFalse: [ aType isDictionary ifFalse: [ all addAll: aType asArray ] ].
	(self entriesOf: aType) do: [ :each | all add: each value ].
	^ all select: [ :each | each isKindOf: YType ]
]

{ #category : 'commands' }
YJudgeCopy >> clear: aDictionary [

	^ self noting: [ manager clear ]
]

{ #category : 'session' }
YJudgeCopy >> connect: aDictionary [
	"Edit the document with others through a server."

	client := YClient document: document url: (aDictionary at: 'url') name: (aDictionary at: 'name').
	client connect.
	^ true
]

{ #category : 'session' }
YJudgeCopy >> cut: aDictionary [
	"Break the connection as a bad network does. The client connects again."

	client breakConnection.
	^ true
]

{ #category : 'operations' }
YJudgeCopy >> decode: aValue [
	"See `decode` in `judge/values.mjs`."

	aValue isString ifTrue: [ ^ aValue ].
	aValue isArray ifTrue: [ ^ aValue collect: [ :each | self decode: each ] ].
	aValue isDictionary ifFalse: [ ^ aValue ].
	^ (aValue includesKey: '$')
		  ifTrue: [ self decode: (aValue at: 'v' ifAbsent: [ nil ]) as: (aValue at: '$') from: aValue ]
		  ifFalse: [ aValue collect: [ :each | self decode: each ] ]
]

{ #category : 'operations' }
YJudgeCopy >> decode: aValue as: aKind from: aDictionary [

	aKind = 'undefined' ifTrue: [ ^ YUndefined default ].
	aKind = 'float' ifTrue: [
			^ {
				  ('NaN' -> Float nan).
				  ('Infinity' -> Float infinity).
				  ('-Infinity' -> Float negativeInfinity).
				  ('-0' -> Float negativeZero) } asDictionary at: aValue ].
	aKind = 'bigint' ifTrue: [ ^ YBigInt value: aValue asInteger ].
	aKind = 'bytes' ifTrue: [ ^ aValue base64Decoded ].
	aKind = 'document' ifTrue: [
			^ YDocument new
				  guid: aValue;
				  yourself ].
	aKind = 'array' ifTrue: [ ^ YArray withAll: (self decode: aValue) ].
	aKind = 'map' ifTrue: [ ^ self putPairs: aValue into: YMap new ].
	aKind = 'text' ifTrue: [ ^ YText from: aValue ].
	aKind = 'xmlText' ifTrue: [ ^ YXmlText from: aValue ].
	aKind = 'hook' ifTrue: [ ^ self putPairs: aValue into: (YXmlHook named: (aDictionary at: 'name')) ].
	aKind = 'fragment' ifTrue: [ ^ YXmlFragment withAll: (self decode: aValue) ].
	aKind = 'element' ifTrue: [
			| element |
			element := YXmlElement named: (aDictionary at: 'name').
			(aDictionary at: 'a') do: [ :pair | element attributeAt: pair first put: (self decode: pair last) ].
			^ element
				  addAll: (self decode: aValue);
				  yourself ].
	self error: 'Unknown kind ' , aKind
]

{ #category : 'commands' }
YJudgeCopy >> difference: aDictionary [

	| vector |
	vector := (aDictionary at: 'vector') base64Decoded.
	^ {
		  (self base64: (document asUpdateSince: vector)).
		  (self base64: (document asUpdateV2Since: vector)) }
]

{ #category : 'session' }
YJudgeCopy >> disconnect: aDictionary [

	client disconnect.
	^ true
]

{ #category : 'accessing' }
YJudgeCopy >> do: aString with: aDictionary [
	"Answer the result of a command of the judge."

	^ document critical: [ self perform: (aString , ':') asSymbol with: aDictionary ]
]

{ #category : 'accessing' }
YJudgeCopy >> document [

	^ document
]

{ #category : 'private' }
YJudgeCopy >> encodeOld: aChange with: anEncoder [
	"Yjs has `undefined` for the value before the first one."

	aChange action = #add ifTrue: [ ^ anEncoder encode: YUndefined default ].
	(aChange oldValue isKindOf: YType) ifTrue: [
			^ OrderedDictionary new
				  at: '$' put: 'type';
				  yourself ].
	^ anEncoder encode: aChange oldValue
]

{ #category : 'targets' }
YJudgeCopy >> entriesOf: aType [

	| entries |
	entries := aType isDictionary
		           ifTrue: [ aType associations ]
		           ifFalse: [
				           ((aType isKindOf: YText) or: [ aType isXmlElement ])
					           ifTrue: [ aType attributes associations ]
					           ifFalse: [ #(  ) ] ].
	^ entries sorted: [ :a :b | a key < b key ]
]

{ #category : 'session' }
YJudgeCopy >> heard: aDictionary [
	"Answer what each client says, in the order of their numbers."

	| states |
	states := client awareness states.
	^ YJsonWriter stringFrom: (states keys asArray sorted collect: [ :each |
				   {
					   each.
					   ((states at: each) at: 'says' ifAbsent: [ nil ]) } ])
]

{ #category : 'commands' }
YJudgeCopy >> history: aDictionary [

	| before |
	^ snapshots asArray collect: [ :each |
			  | encoder old text |
			  encoder := YJudgeEncoder new.
			  old := each documentFrom: document.
			  text := roots first.
			  (YJsonWriter stringFrom: {
					   (encoder encodeDelta: (old getText: 'text') asDelta).
					   (encoder encode: (old getArray: 'array')).
					   (encoder encode: (old getMap: 'map')).
					   (encoder encode: (old getXmlFragment: 'xml')).
					   (encoder encodeDelta: (text asDeltaIn: each since: before)).
					   (encoder encodeDelta: (text asDeltaIn: nil since: each)).
					   (encoder encodeDelta: (text asDeltaIn: each since: before changes: [ :kind :id |
								     OrderedDictionary new
									     at: 'user' put: id client;
									     at: 'type' put: kind asString;
									     yourself ])).
					   (encoder encode: (roots second asArrayIn: each)).
					   (encoder encode: (roots third asDictionaryIn: each)) }) in: [ :result |
					  before := each.
					  result ] ]
]

{ #category : 'session' }
YJudgeCopy >> isSynced: aDictionary [

	^ client isSynced
]

{ #category : 'testing' }
YJudgeCopy >> isTwin [

	^ false
]

{ #category : 'session' }
YJudgeCopy >> leave: aDictionary [

	client release.
	^ true
]

{ #category : 'commands' }
YJudgeCopy >> locate: aDictionary [

	^ (aDictionary at: 'places') collect: [ :each |
		  ((YRelativePosition fromBytes: each base64Decoded) positionIn: document) ifNotNil: [ :position | position unitIndex ] ]
]

{ #category : 'accessing' }
YJudgeCopy >> manager [

	^ manager
]

{ #category : 'private' }
YJudgeCopy >> noteEvent: anEvent of: index [

	| encoder |
	encoder := YJudgeEncoder new.
	events add: {
			(index - 1).
			(anEvent events
				 collect: [ :each |
						 {
							 (each path collect: [ :step |
									  step isString
										  ifTrue: [ step ]
										  ifFalse: [ step - 1 ] ]).
							 (encoder encodeDelta: each unitDelta).
							 ((each keys associations sort: [ :a :b | a key < b key ]) asArray collect: [ :change |
									  {
										  change key.
										  change value action asString.
										  (self encodeOld: change value with: encoder) } ]) } ]
				 as: Array) }
]

{ #category : 'private' }
YJudgeCopy >> noting: aBlock [

	updates := OrderedCollection new.
	events := OrderedCollection new.
	aBlock value.
	^ OrderedDictionary new
		  at: 'updates' put: updates asArray;
		  at: 'events' put: events asArray;
		  yourself
]

{ #category : 'operations' }
YJudgeCopy >> perform: anOperation on: aType [

	(aType isKindOf: YText) ifTrue: [ ^ self performText: anOperation on: aType ].
	aType isXmlFragment ifTrue: [ ^ self performXml: anOperation on: aType ].
	aType isDictionary ifTrue: [ ^ self performMap: anOperation on: aType ].
	self performArray: anOperation on: aType
]

{ #category : 'operations' }
YJudgeCopy >> performArray: anOperation on: anArray [

	| kind at others |
	kind := (anOperation at: 'kind') \\ 4.
	at := (anOperation at: 'index') \\ (anArray size + 1).
	others := (anOperation at: 'others') collect: [ :each | self decode: each ].
	kind = 0 ifTrue: [ ^ anArray insertAll: { others first } at: at + 1 ].
	kind = 1 ifTrue: [ ^ anArray insertAll: others at: at + 1 ].
	kind = 2 ifTrue: [ ^ anArray removeFrom: at + 1 to: (anArray size min: at + (anOperation at: 'count')) ].
	anArray addAll: others
]

{ #category : 'operations' }
YJudgeCopy >> performMap: anOperation on: aMap [

	(anOperation at: 'kind') \\ 4 = 3
		ifTrue: [ aMap removeKey: (anOperation at: 'key') ifAbsent: [ ] ]
		ifFalse: [ aMap at: (anOperation at: 'key') put: (self decode: (anOperation at: 'value')) ]
]

{ #category : 'operations' }
YJudgeCopy >> performText: anOperation on: aText [

	| kind size at end attributes format string |
	kind := (anOperation at: 'kind') \\ 9.
	size := aText size.
	at := (anOperation at: 'index') \\ (size + 1).
	end := size min: at + (anOperation at: 'count').
	attributes := anOperation at: 'attributes'.
	format := anOperation at: 'format'.
	string := anOperation at: 'string'.
	kind <= 2 ifTrue: [ ^ aText insert: string at: at + 1 attributes: attributes ].
	kind = 3 ifTrue: [ ^ aText insert: (self decode: (anOperation at: 'embed')) at: at + 1 attributes: attributes ].
	kind = 4 ifTrue: [ ^ aText removeFrom: at + 1 to: end ].
	kind <= 6 ifTrue: [ ^ aText format: format from: at + 1 to: end ].
	kind = 7 ifTrue: [
			^ aText applyDelta: (YDelta new
					   retain: at attributes: ((anOperation at: 'index') odd ifTrue: [ format ]);
					   insert: string attributes: attributes;
					   delete: end - at;
					   retain: (anOperation at: 'count') attributes: format;
					   yourself) ].
	(anOperation at: 'index') \\ 3 = 0
		ifTrue: [ aText removeAttribute: (anOperation at: 'key') ]
		ifFalse: [ aText attributeAt: (anOperation at: 'key') put: (self decode: (anOperation at: 'value')) ]
]

{ #category : 'operations' }
YJudgeCopy >> performXml: anOperation on: aNode [

	| kind at |
	kind := (anOperation at: 'kind') \\ 4.
	at := (anOperation at: 'index') \\ (aNode size + 1).
	(kind = 3 and: [ aNode isXmlElement ]) ifTrue: [
			^ (anOperation at: 'index') \\ 3 = 0
				  ifTrue: [ aNode removeAttribute: (anOperation at: 'key') ]
				  ifFalse: [ aNode attributeAt: (anOperation at: 'key') put: (self decode: (anOperation at: 'value')) ] ].
	kind = 1 ifTrue: [ ^ aNode add: (self decode: (anOperation at: 'node')) ].
	kind = 2 ifTrue: [ ^ aNode removeFrom: at + 1 to: (aNode size min: at + (anOperation at: 'count')) ].
	aNode insertAll: { (self decode: (anOperation at: 'node')) } at: at + 1
]

{ #category : 'commands' }
YJudgeCopy >> places: aDictionary [

	^ (aDictionary at: 'numbers') collectWithIndex: [ :number :index |
			  | type place |
			  type := self target: {
					          number.
					          (number bitShift: -3) }.
			  type isDictionary
				  ifTrue: [ nil ]
				  ifFalse: [
						  place := YRelativePosition in: type at: number \\ (type size + 1) + 1 assoc: (index odd
								            ifTrue: [ 0 ]
								            ifFalse: [ -1 ]).
						  {
							  (self base64: place asBytes).
							  (YJsonWriter stringFrom: place asJsonValue) } ] ]
]

{ #category : 'operations' }
YJudgeCopy >> putPairs: aCollection into: aMap [

	aCollection do: [ :pair | aMap at: pair first put: (self decode: pair last) ].
	^ aMap
]

{ #category : 'commands' }
YJudgeCopy >> redo: aDictionary [

	^ self noting: [ manager redo ]
]

{ #category : 'session' }
YJudgeCopy >> restore: aDictionary [

	client connect.
	^ true
]

{ #category : 'session' }
YJudgeCopy >> say: aDictionary [

	client awareness localStateAt: 'says' put: (aDictionary at: 'value').
	^ true
]

{ #category : 'initialization' }
YJudgeCopy >> setClient: anInteger gc: aBoolean [

	document := YDocument new
		            clientId: anInteger;
		            isCollecting: aBoolean;
		            yourself.
	roots := {
		         (document getText: 'text').
		         (document getArray: 'array').
		         (document getMap: 'map').
		         (document getXmlFragment: 'xml') }.
	snapshots := OrderedCollection new.
	updates := OrderedCollection new.
	events := OrderedCollection new.
	manager := (YUndoManager onAll: roots)
		           captureTimeout: 1e12;
		           yourself.
	document
		whenUpdatedDo: [ :event | updates add: { (self base64: event update) } ];
		whenUpdatedV2Do: [ :event | updates at: updates size put: updates last , { (self base64: event update) } ].
	roots withIndexDo: [ :root :index | root whenChangedInsideDo: [ :event | self noteEvent: event of: index ] ]
]

{ #category : 'commands' }
YJudgeCopy >> snapshot: aDictionary [

	snapshots add: (YSnapshot of: document).
	^ self noting: [ ]
]

{ #category : 'commands' }
YJudgeCopy >> state: aDictionary [

	| snapshot |
	snapshot := YSnapshot of: document.
	^ OrderedDictionary new
		  at: 'content' put: (YJudgeEncoder encode: roots);
		  at: 'xml' put: roots last string;
		  at: 'vector' put: (self vector: nil);
		  at: 'snapshot' put: (self base64: snapshot asBytes);
		  at: 'snapshotV2' put: (self base64: snapshot asBytesV2);
		  at: 'update' put: (self base64: document asUpdate);
		  at: 'updateV2' put: (self base64: document asUpdateV2);
		  yourself
]

{ #category : 'commands' }
YJudgeCopy >> stop: aDictionary [

	manager stopCapturing.
	^ self noting: [ ]
]

{ #category : 'targets' }
YJudgeCopy >> target: aCollection [

	| type |
	type := roots at: aCollection first \\ roots size + 1.
	aCollection allButFirst do: [ :number |
			| children |
			children := self childrenOf: type.
			children isEmpty ifTrue: [ ^ type ].
			type := children at: number \\ children size + 1 ].
	^ type
]

{ #category : 'commands' }
YJudgeCopy >> undo: aDictionary [

	^ self noting: [ manager undo ]
]

{ #category : 'commands' }
YJudgeCopy >> vector: aDictionary [

	^ self base64: document stateVectorBytes
]
