"
I am a copy that also knows who wrote and who deleted, for a YJudgeAuthorsProgram. `Authors` in `judge/authors-copy.mjs` does the same with the PermanentUserData of Yjs: change both together.

What is to be recorded waits until `settle`, on both sides.

"
Class {
	#name : 'YJudgeAuthorsCopy',
	#superclass : 'YJudgeCopy',
	#instVars : [
		'people',
		'fault'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'private' }
YJudgeAuthorsCopy >> addElement: anItem with: anArray to: aCollection [
	"Elements that follow each other and have the same formatting are told together."

	| last |
	aCollection ifNotEmpty: [
			last := aCollection last.
			(last first = anItem client and: [ last second + last third = anItem clock and: [ last fourth = anArray ] ]) ifTrue: [
				^ last at: 3 put: last third + anItem length ] ].
	aCollection add: {
			anItem client.
			anItem clock.
			anItem length.
			anArray }
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> attach: aDictionary [

	^ self noting: [ self people ]
]

{ #category : 'private' }
YJudgeAuthorsCopy >> comparisonOf: aDictionary [

	^ (self comparisonReader
		   of: roots first
		   from: (snapshots at: (aDictionary at: 'from') + 1)
		   to: (snapshots at: (aDictionary at: 'to') + 1)
		   people: people) comparison
]

{ #category : 'private' }
YJudgeAuthorsCopy >> comparisonReader [

	fault = #lastMarkBlamed ifTrue: [ ^ YJudgeFaultyComparisonReader ].
	fault = #nobodyForgotten ifTrue: [ ^ YJudgeTrustingComparisonReader ].
	^ YTextComparisonReader
]

{ #category : 'private' }
YJudgeAuthorsCopy >> deleters [
	"Answer an array with the client, how many of its elements, and the label. Neighbours with the same label are together."

	| found |
	found := OrderedCollection new.
	document stateVector clientsAndClocksDo: [ :id :end |
			| last |
			last := nil.
			0 to: end - 1 do: [ :clock |
					| label |
					label := people labelOfDeleted: (YId client: id clock: clock).
					(last isNotNil and: [ last third = label ])
						ifTrue: [ last at: 2 put: last second + 1 ]
						ifFalse: [
								found add: (last := {
										         id.
										         1.
										         label }) ] ] ].
	^ (found sort: [ :a :b | a first <= b first ]) asArray
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> deltas: aDictionary [

	| before encoder text |
	encoder := YJudgeEncoder new.
	text := roots first.
	^ snapshots asArray collect: [ :each |
			  | answer |
			  answer := YJsonWriter stringFrom: {
					            (encoder encodeDelta: (text asDeltaIn: each since: before people: people)).
					            (encoder encodeDelta: (text asDeltaIn: nil since: each people: people)) }.
			  before := each.
			  answer ]
]

{ #category : 'initialization' }
YJudgeAuthorsCopy >> fault: aSymbol [

	fault := aSymbol
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> formats: aDictionary [
	"Answer the formatting of each element that is in the text now. Who asks before and after a change sees what the change did."

	| attributes elements encoder |
	attributes := Dictionary new.
	elements := OrderedCollection new.
	encoder := YJudgeEncoder new.
	roots first itemsDo: [ :item |
			item isDeleted ifFalse: [
					item content isFormat
						ifTrue: [ item content applyTo: attributes ]
						ifFalse: [
								self
									addElement: item
									with: ((encoder encodeEntries: attributes) collect: [ :pair |
												 {
													 pair first.
													 (YJsonWriter stringFrom: pair last) } ])
									to: elements ] ] ].
	^ OrderedDictionary new
		  at: 'snapshot' put: (self base64: (YSnapshot of: document) asBytes);
		  at: 'elements' put: elements asArray;
		  yourself
]

{ #category : 'private' }
YJudgeAuthorsCopy >> formattingOf: aSpan [
	"Answer an array for each attribute that changed: its name, how sure it is who did it, and the client and the labels of each candidate."

	^ aSpan formatting associations asArray collect: [ :each |
			  {
				  each key.
				  each value status asString.
				  (each value candidates collect: [ :candidate |
						   {
							   candidate client.
							   candidate labels } ]) } ]
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> isComplete: aDictionary [

	^ (self comparisonOf: aDictionary) isComplete
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> map: aDictionary [

	| number filter |
	number := aDictionary at: 'client'.
	filter := (aDictionary at: 'isFiltering')
		          ifTrue: [ [ :transaction :deleted | transaction origin ~= 'elsewhere' ] ]
		          ifFalse: [ [ true ] ].
	^ self together: [
			  number = document clientId
				  ifTrue: [ self people mapTo: (aDictionary at: 'label') filter: filter ]
				  ifFalse: [ self people map: number to: (aDictionary at: 'label') filter: filter ] ]
]

{ #category : 'private' }
YJudgeAuthorsCopy >> newPeople [

	^ fault ifNil: [ YPermanentUserData on: document ] ifNotNil: [
			  (YJudgeFaultyUserData on: document)
				  fault: fault;
				  yourself ]
]

{ #category : 'accessing' }
YJudgeAuthorsCopy >> order [
	"Answer the first id and the length of each item of the text, in its order. What was deleted still has its place."

	^ Array streamContents: [ :stream |
			  roots first itemsDo: [ :each |
					  stream nextPut: {
							  each client.
							  each clock.
							  each length } ] ]
]

{ #category : 'accessing' }
YJudgeAuthorsCopy >> people [

	^ people ifNil: [
			  people := self newPeople.
			  people deferWrites.
			  people ]
]

{ #category : 'private' }
YJudgeAuthorsCopy >> rangesIn: aDeleteSet [

	^ aDeleteSet clients asArray sorted collect: [ :each |
			  {
				  each.
				  ((aDeleteSet rangesOf: each) asArray collect: [ :range |
						   {
							   range clock.
							   range length } ]) } ]
]

{ #category : 'accessing' }
YJudgeAuthorsCopy >> recordedClients [
	"Answer the clients that the records in the document name. A copy that saw a record before it was replaced can know more of them."

	| users |
	users := self people users.
	^ (users keys flatCollect: [ :each |
		   (YUserRecord from: (users at: each)) ifNil: [ #(  ) ] ifNotNil: [ :record | record clients ] ]) asSet
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> setSnapshots: aDictionary [

	snapshots := (aDictionary at: 'snapshots') asOrderedCollection collect: [ :each | YSnapshot fromBytes: each base64Decoded ].
	^ self noting: [ ]
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> settle: aDictionary [

	^ self together: [ self people settle ]
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> snapshotBytes: aDictionary [

	^ snapshots asArray collect: [ :each | self base64: each asBytes ]
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> spans: aDictionary [
	"Answer what a YTextComparison tells, for the judge to check."

	| encoder |
	encoder := YJudgeEncoder new.
	^ (self comparisonOf: aDictionary) spans collect: [ :each |
			  OrderedDictionary new
				  at: 'kind' put: each kind asString;
				  at: 'client' put: each id client;
				  at: 'clock' put: each id clock;
				  at: 'length' put: each length;
				  at: 'content' put: (encoder encode: each content);
				  at: 'before' put: each positionBefore;
				  at: 'after' put: each positionAfter;
				  at: 'attributesBefore' put: (each attributesBefore ifNotNil: [ :attributes | encoder encodeEntries: attributes ]);
				  at: 'attributesAfter' put: (each attributesAfter ifNotNil: [ :attributes | encoder encodeEntries: attributes ]);
				  at: 'insertion' put: each insertion labels;
				  at: 'deletion' put: (each deletion ifNotNil: [ :deletion | deletion labels ]);
				  at: 'formatting' put: (self formattingOf: each);
				  yourself ]
]

{ #category : 'private' }
YJudgeAuthorsCopy >> together: aBlock [
	"Yjs writes a record in several transactions and I in fewer ones. Tell all of it as one update."

	| before result |
	before := self vector: nil.
	result := self noting: aBlock.
	(result at: 'updates') ifNotEmpty: [ result at: 'updates' put: { (self difference: { ('vector' -> before) } asDictionary) } ].
	^ result
]

{ #category : 'commands' }
YJudgeAuthorsCopy >> told: aDictionary [
	"Answer all that is recorded, the label of each client in the dictionary, and who deleted each element that the document has ever had."

	self people.
	^ OrderedDictionary new
		  at: 'users' put: (YJudgeEncoder encode: people users);
		  at: 'writers' put: ((aDictionary at: 'clients') collect: [ :each | people labelOfClient: each ]);
		  at: 'deleted' put: (people labels collect: [ :label |
						   {
							   label.
							   (self rangesIn: (people deletionsOf: label)) } ]);
		  at: 'deleters' put: self deleters;
		  yourself
]
