"
I am a random program: some copies of one document, some in Pharo, some in Yjs and some in both, change it at the same time and send each other their updates late, twice, merged or in another order. In the end all must hold the same.

My seed decides everything that I do. Give it to run me again:

```smalltalk
YJudgeProgram run: 42 on: (YJudge port: 4000)
```

`fault` makes me go wrong on purpose, to see that the comparison notices it: #lostUpdate keeps the last updates from everybody, and #changedText changes the text of one copy behind the back of the others.
"
Class {
	#name : 'YJudgeProgram',
	#superclass : 'Object',
	#instVars : [
		'seed',
		'random',
		'judge',
		'copies',
		'collecting',
		'updates',
		'waiting',
		'fault',
		'steps',
		'hasOnlyTwins'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'running' }
YJudgeProgram class >> run: anInteger on: aJudge [
	"Run the program with this seed. A difference is an error."

	^ (self seed: anInteger on: aJudge) run
]

{ #category : 'running' }
YJudgeProgram class >> runFrom: first to: last on: aJudge [
	"Run many programs. Answer the seeds of those that made a difference between Pharo and Yjs, with what was different."

	| differences |
	differences := OrderedCollection new.
	first to: last do: [ :seed | (self seed: seed on: aJudge) difference ifNotNil: [ :text | differences add: seed -> text ] ].
	^ differences
]

{ #category : 'instance creation' }
YJudgeProgram class >> seed: anInteger on: aJudge [

	^ self new
		  setSeed: anInteger judge: aJudge;
		  yourself
]

{ #category : 'running' }
YJudgeProgram >> ask: aString of: index [

	^ (copies at: index) do: aString with: Dictionary new
]

{ #category : 'private' }
YJudgeProgram >> base64: aByteArray [

	^ aByteArray base64Encoded reject: [ :each | each isSeparator ]
]

{ #category : 'running' }
YJudgeProgram >> chanceOfCollection [
	"Answer of how many copies in a hundred collect what was deleted."

	^ 60
]

{ #category : 'running' }
YJudgeProgram >> change: index [

	| arguments |
	arguments := {
		             ('operations' -> ((1 to: (random oneOf: #( 1 1 1 2 3 5 ))) collect: [ :each | self operation ])).
		             ('origin' -> ((random chance: 85)
			               ifTrue: [ nil ]
			               ifFalse: [ 'elsewhere' ])) } asDictionary.
	self do: 'change' with: arguments at: index
]

{ #category : 'running' }
YJudgeProgram >> compare [

	| states |
	states := copies collectWithIndex: [ :each :index | self ask: 'state' of: index ].
	states allButFirst do: [ :each |
			#( 'content' 'xml' 'vector' 'snapshot' 'snapshotV2' ) do: [ :aspect |
				YJudgeDivergence check: (each at: aspect) against: (states first at: aspect) for: 'In the end: ' , aspect ] ].
	collecting withIndexDo: [ :each :index | each ifFalse: [ self ask: 'history' of: index ] ]
]

{ #category : 'accessing' }
YJudgeProgram >> copies [

	^ copies
]

{ #category : 'running' }
YJudgeProgram >> copyClass [

	^ YJudgeCopy
]

{ #category : 'running' }
YJudgeProgram >> copyOf: kind at: index client: anInteger [

	| here there |
	here := self copyClass client: anInteger gc: (collecting at: index).
	there := YJudgeNodeCopy on: judge index: index - 1.
	hasOnlyTwins ifTrue: [ ^ YJudgeTwinCopy here: here there: there ].
	kind = #pharo ifTrue: [ ^ here ].
	kind = #node ifTrue: [ ^ there ].
	^ YJudgeTwinCopy here: here there: there
]

{ #category : 'running' }
YJudgeProgram >> deliverTo: index [
	"Hand over some updates that wait: one or several, in order or not, and some stay to come again."

	| queue taken version |
	queue := waiting at: index.
	queue isEmpty ifTrue: [ ^ self ].
	version := 1 + (random below: 2).
	taken := (1 to: 1 + (random below: (queue size min: 6))) collect: [ :each | (self takeFrom: queue) at: version ].
	(random chance: 50) ifTrue: [ taken := { (self merge: taken version: version) } ].
	taken do: [ :each | self give: each version: version to: index ]
]

{ #category : 'running' }
YJudgeProgram >> difference [
	"Run, and answer what was different between Pharo and Yjs, or nil. Copies that stay different in Yjs too are no difference, see docs/convergence.md."

	^ [
		  [
			  self run.
			  nil ]
			  on: YJudgeDivergence
			  do: [ :divergence |
					  self isApartInYjs
						  ifTrue: [ nil ]
						  ifFalse: [ divergence pass ] ] ]
		  on: Error
		  do: [ :error | error description ]
]

{ #category : 'running' }
YJudgeProgram >> do: aString at: index [

	self do: aString with: Dictionary new at: index
]

{ #category : 'running' }
YJudgeProgram >> do: aString with: aDictionary at: index [
	"Let a copy do something, and put the updates that come of it on the way to the others."

	| result |
	result := (copies at: index) do: aString with: aDictionary.
	(result at: 'updates') do: [ :each |
			updates add: each.
			waiting withIndexDo: [ :queue :other | other = index ifFalse: [ queue add: each ] ] ]
]

{ #category : 'making' }
YJudgeProgram >> element: depth [
	"An array of Yjs takes no `undefined` and no BigInt, but an array in it does."

	| value |
	value := self value: depth.
	(value isDictionary and: [ #( 'undefined' 'bigint' ) includes: (value at: '$' ifAbsent: [ nil ]) ]) ifTrue: [ ^ { value } ].
	^ value
]

{ #category : 'making' }
YJudgeProgram >> embed [

	^ random oneOf: {
			  { ('image' -> 'a.png') } asDictionary.
			  (self kind: 'map' value: { { 'k'. 1 } }).
			  (self kind: 'array' value: { 1. 2 }).
			  (self kind: 'text' value: 'in').
			  {
				  ('n' -> 3).
				  ('list' -> { 1. nil. true }) } asDictionary }
]

{ #category : 'accessing' }
YJudgeProgram >> fault: aSymbol [

	fault := aSymbol
]

{ #category : 'making' }
YJudgeProgram >> formatting [

	| result |
	result := Dictionary new.
	1 + (random below: 2) timesRepeat: [
			result at: (random oneOf: #( 'bold' 'italic' 'link' )) put: (random oneOf: {
						 true.
						 true.
						 nil.
						 nil.
						 'x'.
						 (String with: (Character value: 16r1F600)).
						 (1 to: 11) asArray.
						 { ('href' -> 'y') } asDictionary }) ].
	^ result
]

{ #category : 'running' }
YJudgeProgram >> formsOf: anUpdate since: aVector version: version [

	^ version = 1
		  ifTrue: [
				  {
					  (YUpdate version2Of: anUpdate).
					  (YUpdate stateVectorOf: anUpdate).
					  (YUpdate difference: anUpdate since: aVector).
					  (YUpdateObfuscator new obfuscate: anUpdate) } ]
		  ifFalse: [
				  {
					  (YUpdate version1Of: anUpdate).
					  (YUpdate stateVectorOfV2: anUpdate).
					  (YUpdate differenceV2: anUpdate since: aVector).
					  (YUpdateObfuscator new obfuscateV2: anUpdate) } ]
]

{ #category : 'running' }
YJudgeProgram >> give: anUpdate version: anInteger to: index [

	self
		do: 'apply'
		with: {
				('update' -> anUpdate).
				('version' -> anInteger) } asDictionary
		at: index
]

{ #category : 'testing' }
YJudgeProgram >> isApartInYjs [
	"Answer whether the copies stay different in Yjs too. For this I run again, with each copy in Pharo and in Yjs: the two must do the same after each step, and still the copies do not become the same."

	^ [
		  (self class seed: seed on: judge)
			  onlyTwins;
			  run.
		  false ]
		  on: YJudgeDivergence
		  do: [ true ]
]

{ #category : 'making' }
YJudgeProgram >> kind: aString value: anObject [

	^ {
		  ('$' -> aString).
		  ('v' -> anObject) } asDictionary
]

{ #category : 'running' }
YJudgeProgram >> lookAtPlacesIn: index [

	| places |
	places := (copies at: index)
		          do: 'places'
		          with: { ('numbers' -> ((1 to: 6) collect: [ :each | random below: 1000 ])) } asDictionary.
	places := places select: [ :each | each isNotNil ] thenCollect: [ :each | each first ].
	copies do: [ :each | each do: 'locate' with: { ('places' -> places) } asDictionary ]
]

{ #category : 'running' }
YJudgeProgram >> lookAtUpdates [
	"What can be done with an update alone must give the same bytes as in Yjs."

	| some vector |
	updates isEmpty ifTrue: [ ^ self ].
	some := (1 to: 1 + (random below: 5)) collect: [ :each | random oneOf: updates ].
	vector := self ask: 'vector' of: (random below: copies size) + 1.
	#( 1 2 ) do: [ :version |
			| update answers |
			update := self merge: (some collect: [ :each | each at: version ]) version: version.
			answers := judge callAll: (#( 'convert' 'vectorOf' 'since' 'obfuscate' ) collect: [ :each |
						            {
							            ('do' -> each).
							            ('update' -> update).
							            ('vector' -> vector).
							            ('version' -> version) } asDictionary ]).
			YJudgeDifference
				check:
				((self formsOf: update base64Decoded since: vector base64Decoded version: version) collect: [ :each | self base64: each ])
				against: answers
				for: 'convert, vectorOf, since and obfuscate in version ' , version printString ]
]

{ #category : 'running' }
YJudgeProgram >> makeCopies [
	"The first copy is in both, so that every program compares bytes. The others are of any kind."

	| kinds clients |
	kinds := #( twin ) , ((1 to: self numberOfOthers) collect: [ :each | random oneOf: #( twin pharo node ) ]).
	collecting := kinds collect: [ :each | random chance: self chanceOfCollection ].
	clients := OrderedCollection new.
	[ clients size < kinds size ] whileTrue: [
			| client |
			client := (random chance: 50)
				          ifTrue: [ random below: 100 ]
				          ifFalse: [ random next ].
			(clients includes: client) ifFalse: [ clients add: client ] ].
	judge call: {
			('do' -> 'reset').
			('copies' -> (clients asArray with: collecting collect: [ :client :gc |
					  {
						  ('client' -> client).
						  ('gc' -> gc) } asDictionary ])) } asDictionary.
	copies := kinds collectWithIndex: [ :kind :index | self copyOf: kind at: index client: (clients at: index) ].
	waiting := copies collect: [ :each | OrderedCollection new ]
]

{ #category : 'running' }
YJudgeProgram >> merge: aCollection version: version [

	| merged here |
	merged := judge call: {
			          ('do' -> 'merge').
			          ('updates' -> aCollection).
			          ('version' -> version) } asDictionary.
	here := aCollection collect: [ :each | each base64Decoded ].
	here := version = 1
		        ifTrue: [ YUpdate merge: here ]
		        ifFalse: [ YUpdate mergeV2: here ].
	YJudgeDifference check: (self base64: here) against: merged for: 'merge'.
	^ merged
]

{ #category : 'making' }
YJudgeProgram >> node: depth [

	(random chance: 35) ifTrue: [ ^ self kind: 'xmlText' value: self string ].
	(random chance: 8) ifTrue: [
			^ (self kind: 'hook' value: { {
						   'a'.
						   self scalar } })
				  at: 'name' put: 'hook';
				  yourself ].
	^ (self kind: 'element' value: ((1 to: (depth = 0
						      ifTrue: [ 0 ]
						      ifFalse: [ random below: 3 ])) collect: [ :each | self node: depth - 1 ]))
		  at: 'name' put: (random oneOf: #( 'p' 'H1' 'div' ));
		  at: 'a' put: ((random chance: 40)
				   ifTrue: [
						   { {
							   'b'.
							   self string } } ]
				   ifFalse: [ #(  ) ]);
		  yourself
]

{ #category : 'running' }
YJudgeProgram >> numberOfOthers [

	^ 1 + (random below: 3)
]

{ #category : 'running' }
YJudgeProgram >> onlyTwins [
	"Have each copy both in Pharo and in Yjs."

	hasOnlyTwins := true
]

{ #category : 'making' }
YJudgeProgram >> operation [

	^ {
		  ('path' -> ((1 to: 1 + (random below: 3)) collect: [ :each | random below: 32 ])).
		  ('kind' -> (random below: 36)).
		  ('index' -> (random below: 100)).
		  ('count' -> (random below: 8)).
		  ('string' -> self string).
		  ('value' -> (self value: 2)).
		  ('others' -> ((1 to: 1 + (random below: 4)) collect: [ :each | self element: 1 ])).
		  ('embed' -> self embed).
		  ('attributes' -> ((random chance: 60)
			    ifTrue: [ nil ]
			    ifFalse: [ self formatting ])).
		  ('format' -> self formatting).
		  ('node' -> (self node: 2)).
		  ('key' -> (random oneOf: #( 'a' 'b' 'c' ))) } asDictionary
]

{ #category : 'making' }
YJudgeProgram >> plainValue: depth [

	^ (random below: 16)
		  caseOf: {
				  ([ 0 ] -> [ nil ]).
				  ([ 1 ] -> [ true ]).
				  ([ 2 ] -> [ false ]).
				  ([ 3 ] -> [ random below: 200 ]).
				  ([ 4 ] -> [ (random next * (random below: 200000)) negated ]).
				  ([ 5 ] -> [ (random below: 1000) / 8.0 ]).
				  ([ 6 ] -> [ (random below: 1000) / 1000.0 ]).
				  ([ 7 ] -> [ self kind: 'undefined' value: nil ]).
				  ([ 8 ] -> [ self kind: 'float' value: (random oneOf: #( 'NaN' 'Infinity' '-Infinity' '-0' )) ]).
				  ([ 9 ] -> [ self kind: 'bigint' value: random next printString ]).
				  ([ 10 ]
				   -> [
				   self kind: 'bytes' value: (self base64: ((1 to: (random below: 5)) collect: [ :each | random below: 256 ] as: ByteArray)) ]).
				  ([ 11 ] -> [
					   {
						   ('p' -> self scalar).
						   ('q' -> {
							    self scalar.
							    self scalar }) } asDictionary ]).
				  ([ 12 ] -> [
					   {
						   self scalar.
						   self scalar } ]) }
		  otherwise: [ self string ]
]

{ #category : 'running' }
YJudgeProgram >> run [

	self makeCopies.
	steps timesRepeat: [ self step ].
	fault = #lostUpdate ifFalse: [ self settle ].
	fault = #changedText ifTrue: [ self change: 1 ].
	self compare
]

{ #category : 'making' }
YJudgeProgram >> scalar [

	^ random oneOf: { 1. nil. true. 's'. 1.5. -7 }
]

{ #category : 'initialization' }
YJudgeProgram >> setSeed: anInteger judge: aJudge [

	seed := anInteger.
	judge := aJudge.
	random := YJudgeRandom seed: seed.
	updates := OrderedCollection new.
	hasOnlyTwins := false.
	steps := random oneOf: #( 4 10 20 40 80 )
]

{ #category : 'running' }
YJudgeProgram >> settle [
	"Send everybody everything, until nobody learns something new."

	| before after |
	after := self snapshots.
	20 timesRepeat: [
			before := after.
			copies withIndexDo: [ :each :index | copies withIndexDo: [ :other :otherIndex | self synchronise: index with: otherIndex ] ].
			after := self snapshots.
			before = after ifTrue: [ ^ self ] ].
	YJudgeDifference signal: 'The copies do not come to rest'
]

{ #category : 'running' }
YJudgeProgram >> snapshots [

	^ copies collectWithIndex: [ :each :index | (self ask: 'state' of: index) at: 'snapshot' ]
]

{ #category : 'running' }
YJudgeProgram >> step [

	| index chance |
	index := (random below: copies size) + 1.
	chance := random below: 100.
	chance < 55 ifTrue: [ ^ self change: index ].
	chance < 80 ifTrue: [ ^ self deliverTo: index ].
	chance < 85 ifTrue: [ ^ self do: 'undo' at: index ].
	chance < 88 ifTrue: [ ^ self do: 'redo' at: index ].
	chance < 91 ifTrue: [ ^ self do: 'stop' at: index ].
	chance < 92 ifTrue: [ ^ self do: 'clear' at: index ].
	chance < 94 ifTrue: [ ^ self do: 'snapshot' at: index ].
	chance < 96 ifTrue: [ ^ self synchronise: index with: (random below: copies size) + 1 ].
	chance < 98 ifTrue: [ ^ self lookAtPlacesIn: index ].
	self lookAtUpdates
]

{ #category : 'accessing' }
YJudgeProgram >> steps: anInteger [

	steps := anInteger
]

{ #category : 'making' }
YJudgeProgram >> string [

	(random chance: 15) ifTrue: [
			^ random oneOf: {
					  (String with: (Character value: 16r1F600)).
					  ('x' , (String with: (Character value: 16r1F468)) , 'y').
					  ('\"' , String lf).
					  'é'.
					  (String with: (Character value: 16r4E2D)) } ].
	^ String streamContents: [ :stream |
		  1 + (random below: 6) timesRepeat: [ stream nextPut: (Character value: 97 + (random below: 26)) ] ]
]

{ #category : 'running' }
YJudgeProgram >> synchronise: index with: other [
	"Send copy `index` what it does not have of what the other one has."

	| version difference |
	index = other ifTrue: [ ^ self ].
	version := 1 + (random below: 2).
	difference := (copies at: other) do: 'difference' with: { ('vector' -> (self ask: 'vector' of: index)) } asDictionary.
	self give: (difference at: version) version: version to: index
]

{ #category : 'running' }
YJudgeProgram >> takeFrom: aQueue [

	| place |
	place := (random chance: 70)
		         ifTrue: [ 1 ]
		         ifFalse: [ (random below: aQueue size) + 1 ].
	^ (aQueue size = 1 or: [ random chance: 10 ])
		  ifTrue: [ aQueue at: place ]
		  ifFalse: [ aQueue removeAt: place ]
]

{ #category : 'making' }
YJudgeProgram >> typeValue: depth [

	^ (random below: 9)
		  caseOf: {
				  ([ 0 ] -> [ self kind: 'text' value: self string ]).
				  ([ 1 ] -> [ self kind: 'text' value: self string ]).
				  ([ 2 ] -> [ self kind: 'xmlText' value: self string ]).
				  ([ 3 ] -> [ self kind: 'document' value: 'guid' , (random below: 1000) printString ]).
				  ([ 4 ] -> [ self node: depth ]).
				  ([ 5 ] -> [ self kind: 'fragment' value: { (self node: depth) } ]).
				  ([ 6 ] -> [
					   self kind: 'map' value: {
							   {
								   'a'.
								   (self value: depth) }.
							   {
								   'c'.
								   (self value: depth) } } ]) }
		  otherwise: [ self kind: 'array' value: ((1 to: (random below: 4)) collect: [ :each | self element: depth ]) ]
]

{ #category : 'making' }
YJudgeProgram >> value: depth [

	^ (depth > 0 and: [ random chance: 35 ])
		  ifTrue: [ self typeValue: depth - 1 ]
		  ifFalse: [ self plainValue: depth ]
]
