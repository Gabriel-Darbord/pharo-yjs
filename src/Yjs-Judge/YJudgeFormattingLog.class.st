"
I know who formatted each element of a text, in a YJudgeAuthorsProgram. I do not look at the marks in the text, as the comparison of two revisions does. The program asks each copy for the formatting before and after every change that the copy makes itself, and I note the difference.

So I can check what a YTextComparison tells: one of those that it names must have given the element this value between the two revisions.

I also count, as no document can always tell it:

- `numberOfNeedless`: it named several, and only one did it.
- `numberOfMissed`: it named one, and another one did the same without knowing of it.
- `numberOfUnwanted`: it named one alone, and nobody gave the element this value. It comes from changes of several people that met, and the comparison must say that somebody unknown can have done it. There are a few that it cannot see: see docs/authors.md.
"
Class {
	#name : 'YJudgeFormattingLog',
	#superclass : 'Object',
	#instVars : [
		'changes',
		'numberOfChecks',
		'numberOfNeedless',
		'numberOfMissed',
		'places',
		'sharedLabels',
		'numberOfUnwanted'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'accessing' }
YJudgeFormattingLog >> attributeNames [
	"Those that a YJudgeProgram uses."

	^ #( 'bold' 'italic' 'link' )
]

{ #category : 'private' }
YJudgeFormattingLog >> can: aChange be: aCandidate [
	"aCandidate has the client that set a mark, or nil when somebody removed one, and labels. A copy that has only labels which others use too can have lost its record: see sharedLabels:."

	aCandidate first ifNotNil: [ :number | ^ number = aChange client ].
	^ aCandidate last isEmpty or: [ (aCandidate last includesAny: aChange labels) or: [ sharedLabels includesAll: aChange labels ] ]
]

{ #category : 'noting' }
YJudgeFormattingLog >> client: anInteger labels: aCollection update: aByteArray from: aDictionary to: anotherDictionary [
	"The dictionaries are what the copy answered to `formats` before and after. Who writes a new element decides all its attributes, those that it does not have too."

	| before values |
	before := self elementsIn: aDictionary.
	values := Dictionary new.
	(self elementsIn: anotherDictionary) keysAndValuesDo: [ :id :attributes |
			before
				at: id
				ifPresent: [ :old |
						self
							noteFrom: old
							to: attributes
							of: id
							in: values ]
				ifAbsent: [ self attributeNames do: [ :key | values at: id , { key } put: (attributes at: key ifAbsent: [ 'null' ]) ] ] ].
	values ifEmpty: [ ^ self ].
	changes add: (YJudgeFormattingChange new
			 setClient: anInteger
			 labels: aCollection
			 seen: (YSnapshot fromBytes: (aDictionary at: 'snapshot') base64Decoded)
			 update: (YUpdate fromBytes: aByteArray)
			 values: values;
			 before: before;
			 yourself)
]

{ #category : 'private' }
YJudgeFormattingLog >> count: anArray for: anElement doneBy: aCollection among: allChanges [
	"aCollection has the changes that gave the element its value."

	numberOfChecks := numberOfChecks + 1.
	anArray third size = 1 ifTrue: [
			(self hasSeveralIn: aCollection for: anElement among: allChanges) ifTrue: [ numberOfMissed := numberOfMissed + 1 ].
			^ self ].
	(aCollection collect: [ :each | each client ] as: Set) size = 1 ifTrue: [ numberOfNeedless := numberOfNeedless + 1 ]
]

{ #category : 'private' }
YJudgeFormattingLog >> elementsIn: aDictionary [
	"Answer a dictionary from the client and the clock of each element to its attributes."

	| elements |
	elements := Dictionary new.
	(aDictionary at: 'elements') do: [ :each |
			| attributes |
			attributes := Dictionary new.
			each fourth do: [ :pair | attributes at: pair first put: pair last ].
			0 to: each third - 1 do: [ :offset |
					elements
						at: {
								each first.
								(each second + offset) }
						put: attributes ] ].
	^ elements
]

{ #category : 'private' }
YJudgeFormattingLog >> elementsOf: aSpan do: aBlock [

	| client clock |
	client := aSpan at: 'client'.
	clock := aSpan at: 'clock'.
	clock to: clock + (aSpan at: 'length') - 1 do: [ :each | aBlock value: client value: each ]
]

{ #category : 'private' }
YJudgeFormattingLog >> has: aChange setAround: anElement to: aString [
	"Somebody sets an attribute of a range. The range can get text, or a part with another value, of which they did not know. When somebody else clears the other value later, the one of the range shows, and it is right to name who set it. The range can also go over an element that had the value already."

	| range |
	((aChange knew: anElement) and: [
		 changes noneSatisfy: [ :each | (each valueAt: anElement) isNotNil and: [ (aChange saw: each) not ] ] ]) ifTrue: [ ^ false ].
	range := (aChange elementsWith: aString in: anElement third)
		         collect: [ :each | places at: each ifAbsent: [ nil ] ]
		         as: OrderedCollection.
	range removeAllSuchThat: [ :each | each isNil ].
	range ifEmpty: [ ^ false ].
	(aChange found: aString at: anElement) ifTrue: [ ^ true ].
	^ self is: (places at: anElement allButLast) in: range of: aChange
]

{ #category : 'private' }
YJudgeFormattingLog >> hasSeveralIn: aCollection for: anElement among: allChanges [
	"Answer whether two clients did the same without knowing of each other, and nobody changed it afterwards."

	| last |
	last := aCollection reject: [ :each |
			        allChanges anySatisfy: [ :other |
				        (other valueAt: anElement) isNotNil and: [ (aCollection includes: other) not and: [ other saw: each ] ] ] ].
	^ last anySatisfy: [ :one |
		  last anySatisfy: [ :other | one client ~= other client and: [ (one saw: other) not and: [ (other saw: one) not ] ] ] ]
]

{ #category : 'initialization' }
YJudgeFormattingLog >> initialize [

	super initialize.
	changes := OrderedCollection new.
	sharedLabels := #(  ).
	numberOfChecks := numberOfNeedless := numberOfMissed := numberOfUnwanted := 0
]

{ #category : 'private' }
YJudgeFormattingLog >> is: aPlace in: aRange of: aChange [
	"What others wrote at the edge of the range can be in it. Only an element that the change found there tells that the range ends."

	| start end |
	(aPlace between: aRange min and: aRange max) ifTrue: [ ^ true ].
	start := aPlace min: aRange max.
	end := aPlace max: aRange min.
	^ places associations noneSatisfy: [ :each | start < each value and: [ each value < end and: [ aChange found: each key ] ] ]
]

{ #category : 'private' }
YJudgeFormattingLog >> is: anArray rightFor: anElement with: aString among: aCollection [
	"anArray has the attribute, the status, and the candidates."

	| those named isAround |
	those := aCollection select: [ :each | (each valueAt: anElement) = aString ].
	named := aCollection select: [ :change | anArray third anySatisfy: [ :each | self can: change be: each ] ].
	(those includesAny: named) ifTrue: [
			self
				count: anArray
				for: anElement
				doneBy: those
				among: aCollection.
			^ true ].
	isAround := named anySatisfy: [ :each | self has: each setAround: anElement to: aString ].
	those ifNotEmpty: [
			numberOfChecks := numberOfChecks + 1.
			^ isAround ].
	(isAround not and: [ self isSureOf: anArray ]) ifTrue: [ numberOfUnwanted := numberOfUnwanted + 1 ].
	^ true
]

{ #category : 'private' }
YJudgeFormattingLog >> isSureOf: anArray [
	"Answer whether the comparison names one person and nobody else. A label that several copies use can stand for all who met there."

	^ anArray second = 'known' and: [ anArray third noneSatisfy: [ :each | sharedLabels includesAny: each last ] ]
]

{ #category : 'private' }
YJudgeFormattingLog >> noteFrom: aDictionary to: anotherDictionary of: anId in: values [

	aDictionary == anotherDictionary ifTrue: [ ^ self ].
	(aDictionary keys asSet union: anotherDictionary keys) do: [ :key |
			| value |
			value := anotherDictionary at: key ifAbsent: [ 'null' ].
			(aDictionary at: key ifAbsent: [ 'null' ]) = value ifFalse: [ values at: anId , { key } put: value ] ]
]

{ #category : 'accessing' }
YJudgeFormattingLog >> numberOfChecks [

	^ numberOfChecks
]

{ #category : 'accessing' }
YJudgeFormattingLog >> numberOfMissed [

	^ numberOfMissed
]

{ #category : 'accessing' }
YJudgeFormattingLog >> numberOfNeedless [

	^ numberOfNeedless
]

{ #category : 'accessing' }
YJudgeFormattingLog >> numberOfUnwanted [

	^ numberOfUnwanted
]

{ #category : 'initialization' }
YJudgeFormattingLog >> placeElements: aCollection [
	"Remember in which order the elements stand in the text. Each array has a client, a clock and a length."

	places := Dictionary new.
	aCollection do: [ :each |
			0 to: each third - 1 do: [ :offset |
					places
						at: {
								each first.
								(each second + offset) }
						put: places size ] ]
]

{ #category : 'accessing' }
YJudgeFormattingLog >> sharedLabels: aCollection [
	"Say which labels several copies use. When they begin at the same time, the deletions that one of them recorded lose the label: see docs/authors.md. Another copy that removed the same mark after it may still have its own."

	sharedLabels := aCollection
]

{ #category : 'private' }
YJudgeFormattingLog >> valueOf: aString in: aSpan [

	^ (aSpan at: 'attributesAfter')
		  detect: [ :pair | pair first = aString ]
		  ifFound: [ :pair | YJsonWriter stringFrom: pair last ]
		  ifNone: [ 'null' ]
]

{ #category : 'checking' }
YJudgeFormattingLog >> wrongIn: aCollection order: anArray from: aSnapshot to: anotherSnapshot [
	"Answer a sentence for each element of the spans whose formatting is credited to somebody who did not do it. anArray has all elements of the text in their order."

	| wrong between |
	wrong := OrderedCollection new.
	between := changes select: [ :each | (each isIn: anotherSnapshot) and: [ (each isIn: aSnapshot) not ] ].
	self placeElements: anArray.
	aCollection do: [ :span |
			(span at: 'formatting') do: [ :told |
					| value |
					value := self valueOf: told first in: span.
					self elementsOf: span do: [ :client :clock |
							| element |
							element := {
								           client.
								           clock.
								           told first }.
							(self
								 is: told
								 rightFor: element
								 with: value
								 among: between) ifFalse: [
									wrong add: (String streamContents: [ :stream |
												 stream << 'Who formatted '.
												 stream print: element.
												 stream << ': '.
												 stream print: told ]) ] ] ] ].
	^ wrong
]
