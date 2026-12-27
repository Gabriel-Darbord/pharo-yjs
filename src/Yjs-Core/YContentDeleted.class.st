"
I take the place of a content that was deleted and collected. Only the number of elements is left.
"
Class {
	#name : 'YContentDeleted',
	#superclass : 'YContent',
	#instVars : [
		'length'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentDeleted class >> length: anInteger [

	^ self new setLength: anInteger
]

{ #category : 'integration' }
YContentDeleted >> integrateItem: anItem in: aTransaction [

	aTransaction deleteSet addClient: anItem client clock: anItem clock length: length.
	anItem markDeleted
]

{ #category : 'testing' }
YContentDeleted >> isCollected [

	^ true
]

{ #category : 'testing' }
YContentDeleted >> isCountable [

	^ false
]

{ #category : 'joining' }
YContentDeleted >> isMergeable [

	^ true
]

{ #category : 'accessing' }
YContentDeleted >> length [

	^ length
]

{ #category : 'joining' }
YContentDeleted >> mergeWith: aContent [

	length := length + aContent length
]

{ #category : 'accessing' }
YContentDeleted >> ref [

	^ 1
]

{ #category : 'initialization' }
YContentDeleted >> setLength: anInteger [

	length := anInteger
]

{ #category : 'joining' }
YContentDeleted >> splitAt: anInteger [

	| right |
	right := self class length: length - anInteger.
	length := anInteger.
	^ right
]

{ #category : 'accessing' }
YContentDeleted >> values [

	^ #(  )
]

{ #category : 'writing' }
YContentDeleted >> writeOn: anEncoder from: offset [

	anEncoder writeLength: length - offset
]
