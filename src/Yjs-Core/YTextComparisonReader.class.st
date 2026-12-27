"
I walk once through the items of a YText and make the YTextSpans of a YTextComparison. `before` and `after` are the YTextRevisions that I follow on the way, `formats` is the YFormattingReader that tells who changed an attribute, and `attributions` keeps what I was told about each client.
"
Class {
	#name : 'YTextComparisonReader',
	#superclass : 'Object',
	#instVars : [
		'text',
		'people',
		'before',
		'after',
		'spans',
		'attributions',
		'formats'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YTextComparisonReader class >> of: aText from: aSnapshot to: anotherSnapshot people: aPermanentUserData [
	"What the newer revision does not know would look as if somebody had removed it."

	aText document ifNil: [ YError signal: 'The text is in no document' ].
	(anotherSnapshot includesAllOf: aSnapshot) ifFalse: [
		YError signal: 'The newer revision does not have all that the older one has' ].
	^ self new
		  setText: aText
		  before: (YTextRevision at: aSnapshot)
		  after: (YTextRevision at: anotherSnapshot)
		  people: aPermanentUserData
]

{ #category : 'private' }
YTextComparisonReader >> attributionOf: aString [
	"Answer who gave the attribute the value that holds here in the newer text. When nobody is certain, each one who can have done it is a candidate."

	| state candidates |
	state := formats stateOf: aString.
	candidates := OrderedCollection new.
	candidates
		addAll: (state clients collect: [ :each | self insertionOf: each ]);
		addAll: (state labelsOfRemovers collect: [ :each | YAttribution deletionLabels: each ]).
	state oldItemInRange ifNotNil: [ :item |
		(self otherWhoRemoved: item inRangeOf: state mark client) ifNotNil: [ :other | candidates add: other ] ].
	((formats isMissingAuthorOf: aString) or: [ self isUnproven: candidates in: state ]) ifTrue: [
		candidates add: (YAttribution deletionLabels: #(  )) ].
	^ YAttribution anyOf: candidates
]

{ #category : 'reading' }
YTextComparisonReader >> comparison [
	"Items that belong to a revision only in part are cut first, which changes nothing that others can see."

	text document
		transact: [ :transaction |
				self revisions do: [ :each | each snapshot cutItemsIn: transaction ].
				formats := YFormattingReader
					           of: text
					           from: before snapshot
					           to: after snapshot
					           authors: self.
				text itemsDo: [ :each | self readItem: each ].
				self noteLimits ]
		origin: 'cleanup'.
	^ YTextComparison spans: self joinedSpans limitsBefore: before limits limitsAfter: after limits
]

{ #category : 'accessing' }
YTextComparisonReader >> deletionOf: anItem [

	^ YAttribution deletionLabels: (people ifNil: [ #(  ) ] ifNotNil: [ people labelsOfDeleted: anItem id ])
]

{ #category : 'private' }
YTextComparisonReader >> formattingOf: aSpan [
	"Answer who changed which attribute. Text that came or went has its formatting from there."

	| changed old new |
	changed := OrderedDictionary new.
	old := aSpan attributesBefore ifNil: [ ^ changed ].
	new := aSpan attributesAfter ifNil: [ ^ changed ].
	old keys , (new keys reject: [ :each | old includesKey: each ]) do: [ :key |
			(YValue is: (old at: key ifAbsent: [ nil ]) flatSameAs: (new at: key ifAbsent: [ nil ])) ifFalse: [
				changed at: key put: (self attributionOf: key) ] ].
	^ changed
]

{ #category : 'initialization' }
YTextComparisonReader >> initialize [

	super initialize.
	spans := OrderedCollection new.
	attributions := Dictionary new
]

{ #category : 'accessing' }
YTextComparisonReader >> insertionOf: aClient [

	^ attributions
		  at: aClient
		  ifAbsentPut: [ YAttribution client: aClient labels: (people ifNil: [ #(  ) ] ifNotNil: [ people labelsOfClient: aClient ]) ]
]

{ #category : 'private' }
YTextComparisonReader >> isUnproven: aCollection in: aFormattingState [
	"People who work offline can leave a value that none of them chose. Answer whether none of the candidates surely chose this one."

	aFormattingState isCertain ifTrue: [ ^ false ].
	^ aCollection noneSatisfy: [ :each |
		  each isUnknown or: [ each labels anySatisfy: [ :label | (YFormattingProof that: label chose: aFormattingState) isGiven ] ] ]
]

{ #category : 'private' }
YTextComparisonReader >> joinedSpans [

	| joined run |
	joined := OrderedCollection new.
	spans ifEmpty: [ ^ joined ].
	run := OrderedCollection with: spans first.
	spans allButFirstDo: [ :each |
			(run last canJoin: each) ifFalse: [
					joined add: (run first joined: run allButFirst).
					run := OrderedCollection new ].
			run add: each ].
	joined add: (run first joined: run allButFirst).
	^ joined
]

{ #category : 'private' }
YTextComparisonReader >> kindOf: anItem [
	"Answer nil when neither of the revisions has it."

	| wasThere isThere |
	wasThere := before includes: anItem.
	isThere := after includes: anItem.
	wasThere ifFalse: [ ^ isThere ifTrue: [ #added ] ].
	^ isThere
		  ifTrue: [ #kept ]
		  ifFalse: [ #removed ]
]

{ #category : 'private' }
YTextComparisonReader >> labelsOfDeleted: anId length: anInteger do: aBlock [

	people
		ifNil: [ aBlock value: anId clock value: anInteger value: #(  ) ]
		ifNotNil: [ people labelsOfDeleted: anId length: anInteger do: aBlock ]
]

{ #category : 'private' }
YTextComparisonReader >> noteLimits [

	| lost |
	lost := spans select: [ :each | each isLost ].
	before noteLimitsIn: text lost: ((lost reject: [ :each | each isAdded ]) sumNumbers: [ :each | each length ]).
	after noteLimitsIn: text lost: ((lost reject: [ :each | each isRemoved ]) sumNumbers: [ :each | each length ])
]

{ #category : 'private' }
YTextComparisonReader >> otherWhoRemoved: anItem inRangeOf: aClient [
	"Somebody else can have removed the mark in a range, when who set the range did not know of it. Answer nil when nothing says so."

	| deletion |
	deletion := self deletionOf: anItem.
	^ (deletion labels isEmpty or: [ deletion isKnown and: [ deletion labels = (self insertionOf: aClient) labels ] ]) ifFalse: [
		  deletion ]
]

{ #category : 'reading' }
YTextComparisonReader >> partsOf: anItem kind: aSymbol do: aBlock [
	"Evaluate aBlock with the first and the last unit of each part that was removed by the same people. Somebody can have recorded the half of a character. Then it belongs to the first of the two parts."

	| done |
	aSymbol = #removed ifFalse: [ ^ aBlock value: 1 value: anItem length value: nil ].
	done := 0.
	self labelsOfDeleted: anItem id length: anItem length do: [ :start :length :labels |
			| end |
			end := start - anItem clock + length.
			(end < anItem length and: [ anItem content cutsPairAt: end ]) ifTrue: [ end := end + 1 ].
			end > done ifTrue: [
					aBlock value: done + 1 value: end value: (YAttribution deletionLabels: labels).
					done := end ] ]
]

{ #category : 'reading' }
YTextComparisonReader >> place: aSpan [
	"Tell aSpan where it stands in both revisions, and go on behind it."

	aSpan
		positionBefore: before position attributes: (aSpan isAdded ifFalse: [ before attributes copy ]);
		positionAfter: after position attributes: (aSpan isRemoved ifFalse: [ after attributes copy ]);
		formatting: (self formattingOf: aSpan).
	spans add: aSpan.
	aSpan isLost ifTrue: [ ^ self ].
	aSpan isAdded ifFalse: [ before advance: aSpan size ].
	aSpan isRemoved ifFalse: [ after advance: aSpan size ]
]

{ #category : 'reading' }
YTextComparisonReader >> readItem: anItem [

	| kind |
	formats read: anItem.
	kind := self kindOf: anItem.
	kind ifNil: [ ^ self ].
	anItem content isFormat ifTrue: [ ^ self revisions do: [ :each | each readMark: anItem ] ].
	(anItem isCountable or: [ anItem content isCollected ]) ifFalse: [ ^ self ].
	self partsOf: anItem kind: kind do: [ :first :last :deletion |
			self place: ((self
					  spanOf: anItem
					  from: first
					  to: last
					  kind: kind)
					 deletion: deletion;
					 yourself) ].
	anItem content isCollected ifTrue: [ self revisions do: [ :each | each lose: anItem ] ]
]

{ #category : 'private' }
YTextComparisonReader >> revisions [

	^ {
		  before.
		  after }
]

{ #category : 'initialization' }
YTextComparisonReader >> setText: aText before: aRevision after: anotherRevision people: aPermanentUserData [

	text := aText.
	before := aRevision.
	after := anotherRevision.
	people := aPermanentUserData
]

{ #category : 'reading' }
YTextComparisonReader >> spanOf: anItem from: first to: last kind: aSymbol [
	"An object in a text is an item of its own."

	| content |
	content := anItem content isText
		           ifTrue: [ YUtf16 stringFrom: (anItem content unitsFrom: first to: last) ]
		           ifFalse: [ anItem content isCollected ifFalse: [ anItem content lastValue ] ].
	^ (YTextSpan
		   kind: aSymbol
		   id: (YId client: anItem client clock: anItem clock + first - 1)
		   length: last - first + 1
		   content: content)
		  isLost: anItem content isCollected;
		  insertion: (self insertionOf: anItem client);
		  yourself
]
