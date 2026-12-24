"
I am where a YRelativePosition stands now: `index` in `type`, counted as Pharo does, so that inserting at `index` inserts there. `unitIndex` is the same place as JavaScript counts it, from 0 and in UTF-16 units.
"
Class {
	#name : 'YPosition',
	#superclass : 'Object',
	#instVars : [
		'type',
		'index',
		'unitIndex',
		'assoc'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YPosition class >> type: aType index: anInteger unitIndex: unitIndex assoc: anAssoc [

	^ self new
		  setType: aType
		  index: anInteger
		  unitIndex: unitIndex
		  assoc: anAssoc
]

{ #category : 'accessing' }
YPosition >> assoc [

	^ assoc
]

{ #category : 'accessing' }
YPosition >> index [

	^ index
]

{ #category : 'printing' }
YPosition >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: index;
		nextPut: $)
]

{ #category : 'initialization' }
YPosition >> setType: aType index: anInteger unitIndex: aNumber assoc: anAssoc [

	type := aType.
	index := anInteger.
	unitIndex := aNumber.
	assoc := anAssoc
]

{ #category : 'accessing' }
YPosition >> type [

	^ type
]

{ #category : 'accessing' }
YPosition >> unitIndex [

	^ unitIndex
]
