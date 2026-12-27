"
I am a random program of three to five copies whose people say who they are, with the labels of a YPermanentUserData in Pharo and of a PermanentUserData in Yjs. Some copies lose the network for a while and come back. Some begin to record late, some never. A label can belong to several copies, and a client can get several labels.

In the end all copies hold the same records. A copy that is in both gives the same answers for each element, and tells the same changes between its snapshots. The judge builds both texts of each YTextComparison again from its spans, and looks up who removed each element. Who formatted it is checked against my `formattingLog`. The same is then done by somebody new, who has only the saved bytes of one copy.

`fault` is one of a YJudgeFaultyUserData, or #lastMarkBlamed for a YJudgeFaultyComparisonReader, or #nobodyForgotten for a YJudgeTrustingComparisonReader, or one of my superclass.
"
Class {
	#name : 'YJudgeAuthorsProgram',
	#superclass : 'YJudgeProgram',
	#instVars : [
		'offline',
		'mapped',
		'labels',
		'clients',
		'hasFailedInYjs',
		'numberOfComparisons',
		'formattingLog',
		'chanceOfFormatting'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'running' }
YJudgeAuthorsProgram >> chanceOfCollection [

	^ 25
]

{ #category : 'accessing' }
YJudgeAuthorsProgram >> clients [
	"The last two belong to nobody here."

	^ clients asArray , #( 1000 1001 )
]

{ #category : 'comparing' }
YJudgeAuthorsProgram >> compare [

	| records |
	super compare.
	1 to: copies size do: [ :index | self do: 'snapshot' at: index ].
	records := copies collect: [ :each | self recordsOf: each ].
	records allButFirst do: [ :each | YJudgeDivergence check: each against: records first for: 'In the end: who did it' ].
	copies withIndexDo: [ :each :index | self compareChangesOf: each gc: (collecting at: index) ].
	self compareReaderOf: (random below: copies size) + 1
]

{ #category : 'comparing' }
YJudgeAuthorsProgram >> compareChangesOf: aCopy gc: aBoolean [

	| last |
	aBoolean ifFalse: [ aCopy do: 'deltas' with: Dictionary new ].
	aCopy isTwin ifFalse: [ ^ self ].
	last := (aCopy do: 'snapshotBytes' with: Dictionary new) size - 1.
	0 to: last - 1 do: [ :from | self compareFrom: from to: from + 1 of: aCopy ].
	self compareFrom: 0 to: last of: aCopy
]

{ #category : 'comparing' }
YJudgeAuthorsProgram >> compareFrom: first to: last of: aTwin [
	"Text that was collected is not there to compare. Both sides have to say so."

	| arguments spans snapshots |
	arguments := {
		             ('from' -> first).
		             ('to' -> last) } asDictionary.
	(aTwin do: 'isComplete' with: arguments) ifFalse: [ ^ self ].
	spans := aTwin here do: 'spans' with: arguments.
	arguments at: 'spans' put: spans.
	numberOfComparisons := numberOfComparisons + 1.
	YJudgeDifference check: #(  ) against: (aTwin there do: 'check' with: arguments) for: 'What is wrong with the spans'.
	snapshots := (aTwin here do: 'snapshotBytes' with: Dictionary new) collect: [ :each | YSnapshot fromBytes: each base64Decoded ].
	formattingLog sharedLabels: self sharedLabels.
	YJudgeDifference
		check: #(  )
		against: (formattingLog
				 wrongIn: spans
				 order: aTwin here order
				 from: (snapshots at: first + 1)
				 to: (snapshots at: last + 1)) asArray
		for: 'What is wrong with who formatted'
]

{ #category : 'comparing' }
YJudgeAuthorsProgram >> compareReaderOf: index [
	"Somebody new reads the saved bytes, and writes nothing. That one knows the clients that the records name. The source can remember one more, from a record that was replaced."

	| source reader version bytes result expected |
	source := copies at: index.
	judge call: {
			('do' -> 'add').
			('copy' -> {
				 ('client' -> 2000).
				 ('gc' -> (collecting at: index)) } asDictionary) } asDictionary.
	collecting := collecting copyWith: (collecting at: index).
	reader := self copyOf: #twin at: copies size + 1 client: 2000.
	version := 1 + (random below: 2).
	bytes := (source do: 'difference' with: { ('vector' -> (self base64: #[ 0 ])) } asDictionary) at: version.
	reader do: 'apply' with: {
			('update' -> bytes).
			('version' -> version) } asDictionary.
	result := reader do: 'attach' with: Dictionary new.
	expected := self recordsOf: source.
	expected at: 2 put: (self clients collect: [ :each | reader here recordedClients includes: each ]).
	YJudgeDifference
		check: #(  ) against: (result at: 'updates') for: 'A reader writes';
		check: (self recordsOf: reader) against: expected for: 'Who did it, for somebody new'.
	reader do: 'setSnapshots' with: { ('snapshots' -> (source do: 'snapshotBytes' with: Dictionary new)) } asDictionary.
	self compareChangesOf: reader gc: (collecting at: index)
]

{ #category : 'running' }
YJudgeAuthorsProgram >> copyClass [

	^ YJudgeAuthorsCopy
]

{ #category : 'running' }
YJudgeAuthorsProgram >> copyOf: kind at: index client: anInteger [

	| copy |
	clients add: anInteger.
	copy := super copyOf: kind at: index client: anInteger.
	(#( writerBlamed recordedTwice shiftedRange lastMarkBlamed nobodyForgotten ) includes: fault) ifTrue: [ copy isTwin ifTrue: [ copy here fault: fault ] ].
	^ copy
]

{ #category : 'running' }
YJudgeAuthorsProgram >> deliverTo: index [

	(offline includes: index) ifFalse: [ super deliverTo: index ]
]

{ #category : 'running' }
YJudgeAuthorsProgram >> difference [
	"Yjs fails when the update that takes a record away comes before the one with the record that replaces it, and it knows no labels from then on: see judge/authors.mjs. Such a program can go no further."

	| difference |
	difference := super difference.
	hasFailedInYjs := difference isNotNil and: [ difference includesSubstring: 'at initUser' ].
	^ hasFailedInYjs ifFalse: [ difference ]
]

{ #category : 'running' }
YJudgeAuthorsProgram >> do: aString with: aDictionary at: index [
	"What a copy changes itself goes into my log."

	| before sent |
	(#( 'change' 'undo' 'redo' ) includes: aString) ifFalse: [ ^ super do: aString with: aDictionary at: index ].
	before := self ask: 'formats' of: index.
	sent := updates size.
	super do: aString with: aDictionary at: index.
	updates size > sent ifFalse: [ ^ self ].
	formattingLog
		client: (clients at: index)
		labels: (self labelsAt: index for: aDictionary)
		update: (updates at: sent + 1) first base64Decoded
		from: before
		to: (self ask: 'formats' of: index)
]

{ #category : 'accessing' }
YJudgeAuthorsProgram >> formattingLog [

	^ formattingLog
]

{ #category : 'testing' }
YJudgeAuthorsProgram >> hasFailedInYjs [

	^ hasFailedInYjs
]

{ #category : 'private' }
YJudgeAuthorsProgram >> labelsAt: index for: aDictionary [
	"Answer the labels under which the copy records what it deletes. A filter can leave out what has an origin. An undo names none, and a change can have nil."

	(aDictionary at: 'origin' ifAbsent: [ nil ]) ifNotNil: [ ^ #(  ) ].
	^ labels select: [ :each | mapped includes: index -> each ]
]

{ #category : 'running' }
YJudgeAuthorsProgram >> makeCopies [

	super makeCopies.
	1 to: copies size do: [ :index | (random chance: 60) ifTrue: [ self mapAt: index ] ]
]

{ #category : 'running' }
YJudgeAuthorsProgram >> map: anInteger to: aString at: index [
	"Yjs would record each deletion twice when a copy maps a label twice, and Pharo does not. It would also add a client twice."

	((mapped includes: index -> aString) or: [
			 mapped includes: {
					 anInteger.
					 aString } ]) ifTrue: [ ^ self ].
	mapped
		add: index -> aString;
		add: {
				anInteger.
				aString }.
	self
		do: 'map'
		with: {
				('client' -> anInteger).
				('label' -> aString).
				('isFiltering' -> (random chance: 25)) } asDictionary
		at: index
]

{ #category : 'running' }
YJudgeAuthorsProgram >> mapAt: index [
	"Mostly somebody says who they are. Sometimes they say it of somebody else."

	| number |
	number := (random chance: 90)
		          ifTrue: [ clients at: index ]
		          ifFalse: [ random oneOf: self clients ].
	self map: number to: (random oneOf: labels) at: index
]

{ #category : 'running' }
YJudgeAuthorsProgram >> moveNetworkOf: index [
	"Who comes back gets all that the others have, and they get theirs."

	(offline includes: index) ifFalse: [ ^ offline add: index ].
	offline remove: index.
	1 to: copies size do: [ :other |
			self
				synchronise: index with: other;
				synchronise: other with: index ]
]

{ #category : 'accessing' }
YJudgeAuthorsProgram >> numberOfComparisons [
	"Answer how many comparisons of two revisions had all their text."

	^ numberOfComparisons
]

{ #category : 'running' }
YJudgeAuthorsProgram >> numberOfOthers [

	^ 2 + (random below: 3)
]

{ #category : 'making' }
YJudgeAuthorsProgram >> operation [
	"Most of it happens in the text. In some programs several people format it, with one attribute and long ranges, so that these meet. The others remove more than other programs do."

	| operation |
	operation := super operation.
	(random chance: 75) ifFalse: [ ^ operation ].
	operation at: 'path' put: #( 0 ).
	(random chance: chanceOfFormatting) ifTrue: [
			operation
				at: 'kind' put: 5;
				at: 'count' put: (random below: 24);
				at: 'format' put: { ('bold' -> (random oneOf: #( true true nil 'x' ))) } asDictionary.
			^ operation ].
	(random chance: 30) ifTrue: [ operation at: 'kind' put: (random oneOf: #( 4 7 )) ].
	^ operation
]

{ #category : 'comparing' }
YJudgeAuthorsProgram >> recordsOf: aCopy [
	"Answer what is the same in all copies. Which label comes first is not: see docs/authors.md."

	| told |
	told := aCopy do: 'told' with: { ('clients' -> self clients) } asDictionary.
	^ {
		  (told at: 'users').
		  ((told at: 'writers') collect: [ :each | each isNotNil ]).
		  ((told at: 'deleted') asArray sorted: [ :a :b | a first < b first ]).
		  ((told at: 'deleters') inject: 0 into: [ :sum :each | each last ifNil: [ sum ] ifNotNil: [ sum + each second ] ]) }
]

{ #category : 'initialization' }
YJudgeAuthorsProgram >> setSeed: anInteger judge: aJudge [

	super setSeed: anInteger judge: aJudge.
	steps := random oneOf: #( 10 20 40 80 ).
	chanceOfFormatting := random oneOf: #( 0 0 70 ).
	clients := OrderedCollection new.
	offline := Set new.
	mapped := Set new.
	labels := #( 'user a' 'user b' 'user c' 'user d' ).
	hasFailedInYjs := false.
	numberOfComparisons := 0.
	formattingLog := YJudgeFormattingLog new
]

{ #category : 'running' }
YJudgeAuthorsProgram >> settle [
	"What somebody records can make somebody else record something again."

	| before after |
	offline removeAll.
	after := self snapshots.
	20 timesRepeat: [
			before := after.
			1 to: copies size do: [ :index | self do: 'settle' at: index ].
			super settle.
			after := self snapshots.
			before = after ifTrue: [ ^ self ] ].
	YJudgeDifference signal: 'The records do not come to rest'
]

{ #category : 'private' }
YJudgeAuthorsProgram >> sharedLabels [
	"Answer the labels under which several copies record what they delete."

	^ labels select: [ :label | ((1 to: copies size) count: [ :index | mapped includes: index -> label ]) > 1 ]
]

{ #category : 'running' }
YJudgeAuthorsProgram >> step [

	| index chance |
	index := (random below: copies size) + 1.
	chance := random below: 100.
	chance < 5 ifTrue: [ ^ self mapAt: index ].
	chance < 18 ifTrue: [ ^ self do: 'settle' at: index ].
	chance < 28 ifTrue: [ ^ self do: 'snapshot' at: index ].
	chance < 33 ifTrue: [ ^ self moveNetworkOf: index ].
	super step
]

{ #category : 'making' }
YJudgeAuthorsProgram >> string [
	"The same words come again and again, and so do characters that take two elements."

	| wide |
	wide := String with: (Character value: 16r1F600).
	^ (random chance: 50)
		  ifTrue: [
				  random oneOf: {
						  'the '.
						  'the the '.
						  wide.
						  (wide , 'ab').
						  ('the ' , wide , wide , ' the') } ]
		  ifFalse: [ super string ]
]

{ #category : 'running' }
YJudgeAuthorsProgram >> synchronise: index with: other [

	((offline includes: index) or: [ offline includes: other ]) ifFalse: [ super synchronise: index with: other ]
]
