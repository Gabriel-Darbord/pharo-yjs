"
I am one of the two states that a YTextComparisonReader follows: the `position` in the text as it was at my `snapshot`, and the `attributes` that hold there. `limits` has a sentence for each thing that I cannot know.

When an item was in my state and its content is lost, I do not know from there on how many characters came before, nor which formatting holds. `isKnown` is false then.
"
Class {
	#name : 'YTextRevision',
	#superclass : 'Object',
	#instVars : [
		'snapshot',
		'position',
		'attributes',
		'isKnown',
		'limits'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YTextRevision class >> at: aSnapshot [

	^ self new setSnapshot: aSnapshot
]

{ #category : 'reading' }
YTextRevision >> advance: anInteger [

	position := position + anInteger
]

{ #category : 'accessing' }
YTextRevision >> attributes [
	"Answer what holds for the next character, or nil."

	^ isKnown ifTrue: [ attributes ]
]

{ #category : 'testing' }
YTextRevision >> includes: anItem [

	^ snapshot includes: anItem
]

{ #category : 'initialization' }
YTextRevision >> initialize [

	super initialize.
	position := 1.
	attributes := OrderedDictionary new.
	limits := OrderedCollection new.
	isKnown := true
]

{ #category : 'accessing' }
YTextRevision >> limits [

	^ limits
]

{ #category : 'reading' }
YTextRevision >> lose: anItem [
	"The content of anItem was collected. It can have been text or formatting."

	(self includes: anItem) ifTrue: [ isKnown := false ]
]

{ #category : 'reading' }
YTextRevision >> noteLimitsIn: aText lost: anInteger [
	"anInteger is how many of my elements are lost."

	| store |
	store := aText document store.
	(aText item isNotNil and: [ (aText item content values identityIncludes: aText) not ]) ifTrue: [
		limits add: 'The text itself was removed and collected.' ].
	anInteger > 0 ifTrue: [
		limits add: ('The document has thrown away {1} elements that were removed: see YDocument>>isCollecting:.' format: { anInteger }) ].
	snapshot stateVector clientsAndClocksDo: [ :client :clock |
		(store clockOf: client) < clock ifTrue: [ ^ limits add: 'The document has not received all that the revision holds.' ] ]
]

{ #category : 'accessing' }
YTextRevision >> position [
	"Answer where the next character stands, or nil."

	^ isKnown ifTrue: [ position ]
]

{ #category : 'reading' }
YTextRevision >> readMark: anItem [

	(self includes: anItem) ifTrue: [ anItem content applyTo: attributes ]
]

{ #category : 'initialization' }
YTextRevision >> setSnapshot: aSnapshot [

	snapshot := aSnapshot
]

{ #category : 'accessing' }
YTextRevision >> snapshot [

	^ snapshot
]
