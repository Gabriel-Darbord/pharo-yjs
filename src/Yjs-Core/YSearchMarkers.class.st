"
I remember some places in a list, so that a program that writes near its last change does not search from the beginning.

The places matter for more than speed: when deleted items stand at an index, it depends on where the search began which of them a new item gets as its neighbour. So I keep the same places as Yjs, and a document that is edited in the same way becomes the same bytes.

Reference: `AbstractType.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YSearchMarkers',
	#superclass : 'Object',
	#instVars : [
		'type',
		'markers'
	],
	#classVars : [
		'Stamp'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'accessing' }
YSearchMarkers class >> maximumSize [

	^ 80
]

{ #category : 'accessing' }
YSearchMarkers class >> nextStamp [

	^ Stamp := (Stamp ifNil: [ 0 ]) + 1
]

{ #category : 'instance creation' }
YSearchMarkers class >> on: aType [

	^ self new setType: aType
]

{ #category : 'updating' }
YSearchMarkers >> clear [

	markers := OrderedCollection new
]

{ #category : 'private' }
YSearchMarkers >> doesFollowInTime: anItem [
	"Answer whether anItem was made right after the one on its left."

	^ anItem left client = anItem client and: [ anItem left endClock = anItem clock ]
]

{ #category : 'accessing' }
YSearchMarkers >> find: index [
	"Answer a marker near index, or nil when the beginning is as good. An item goes back to the beginning of a run that will be joined, so that the marker stays right after that."

	| marker item itemIndex |
	(type start isNil or: [ index = 0 ]) ifTrue: [ ^ nil ].
	marker := self nearestTo: index.
	item := type start.
	itemIndex := 0.
	marker ifNotNil: [
			item := marker item.
			itemIndex := marker index.
			marker stamp: self class nextStamp ].
	[ item right isNotNil and: [ itemIndex < index and: [ (item isVisible and: [ index < (itemIndex + item length) ]) not ] ] ]
		whileTrue: [
				item isVisible ifTrue: [ itemIndex := itemIndex + item length ].
				item := item right ].
	[ item left isNotNil and: [ itemIndex > index or: [ self doesFollowInTime: item ] ] ] whileTrue: [
			item := item left.
			item isVisible ifTrue: [ itemIndex := itemIndex - item length ] ].
	^ (marker isNotNil and: [ (marker distanceTo: itemIndex) < (type length / self class maximumSize) ])
		  ifTrue: [ self move: marker to: item index: itemIndex ]
		  ifFalse: [ self mark: item index: itemIndex ]
]

{ #category : 'updating' }
YSearchMarkers >> item: anItem takesOver: another [
	"another becomes the end of anItem."

	markers do: [ :each | each item == another ifTrue: [ each moveToJoined: anItem ] ]
]

{ #category : 'accessing' }
YSearchMarkers >> last [
	"Answer the marker with the highest index, or nil."

	| last |
	markers do: [ :each | each index > (last ifNil: [ 0 ] ifNotNil: [ last index ]) ifTrue: [ last := each ] ].
	^ last
]

{ #category : 'private' }
YSearchMarkers >> mark: anItem index: anInteger [
	"The marker that was not used for the longest time goes to the new place when there are many."

	| marker |
	marker := markers size < self class maximumSize
		          ifTrue: [ markers add: YSearchMarker new ]
		          ifFalse: [ markers detectMin: [ :each | each stamp ] ].
	^ self move: marker to: anItem index: anInteger
]

{ #category : 'private' }
YSearchMarkers >> markersMovedToVisible [

	| kept |
	kept := OrderedCollection new: markers size.
	markers reverseDo: [ :each | each moveToVisible ifTrue: [ kept addFirst: each ] ].
	^ kept
]

{ #category : 'private' }
YSearchMarkers >> move: aMarker to: anItem index: anInteger [

	aMarker
		item: anItem index: anInteger;
		stamp: self class nextStamp.
	^ aMarker
]

{ #category : 'private' }
YSearchMarkers >> nearestTo: index [

	| nearest |
	markers do: [ :each |
		(nearest isNil or: [ (nearest distanceTo: index) >= (each distanceTo: index) ]) ifTrue: [ nearest := each ] ].
	^ nearest
]

{ #category : 'initialization' }
YSearchMarkers >> setType: aType [

	type := aType.
	markers := OrderedCollection new
]

{ #category : 'updating' }
YSearchMarkers >> shiftFrom: index by: count [
	"count elements are inserted at index, or deleted when it is negative."

	count > 0 ifTrue: [ markers := self markersMovedToVisible ].
	markers do: [ :each |
		(index < each index or: [ count > 0 and: [ index = each index ] ]) ifTrue: [ each index: (index max: each index + count) ] ]
]
