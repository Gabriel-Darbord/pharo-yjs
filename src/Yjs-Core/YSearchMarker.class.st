"
I remember where an item is: `index` elements stand before it. `stamp` tells when I was used last.
"
Class {
	#name : 'YSearchMarker',
	#superclass : 'Object',
	#instVars : [
		'item',
		'index',
		'stamp'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'accessing' }
YSearchMarker >> distanceTo: anInteger [

	^ (index - anInteger) abs
]

{ #category : 'accessing' }
YSearchMarker >> index [

	^ index
]

{ #category : 'accessing' }
YSearchMarker >> index: anInteger [

	index := anInteger
]

{ #category : 'accessing' }
YSearchMarker >> item [

	^ item
]

{ #category : 'accessing' }
YSearchMarker >> item: anItem [

	item := anItem.
	anItem isMarked: true
]

{ #category : 'accessing' }
YSearchMarker >> item: anItem index: anInteger [
	"Point to another item."

	item ifNotNil: [ item isMarked: false ].
	self item: anItem.
	index := anInteger
]

{ #category : 'accessing' }
YSearchMarker >> moveToJoined: anItem [
	"My item becomes the end of anItem. As in Yjs, anItem does not learn that it has a marker, so another one may come to it."

	item := anItem.
	anItem isVisible ifTrue: [ index := index - anItem length ]
]

{ #category : 'accessing' }
YSearchMarker >> moveToVisible [
	"Point to an item that is not deleted and counts, on the left. Answer false when there is none, or when it has a marker already."

	| place |
	place := item.
	place isMarked: false.
	[ place isNotNil and: [ place isVisible not ] ] whileTrue: [
			place := place left.
			(place isNotNil and: [ place isVisible ]) ifTrue: [ index := index - place length ] ].
	(place isNil or: [ place isMarked ]) ifTrue: [ ^ false ].
	self item: place.
	^ true
]

{ #category : 'accessing' }
YSearchMarker >> stamp [

	^ stamp
]

{ #category : 'accessing' }
YSearchMarker >> stamp: anInteger [

	stamp := anInteger
]
