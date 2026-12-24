"
I stand for elements that were deleted together with the type that held them. Nothing of them is left but their clocks, so that a later element of the same client keeps its number. I am `GC` in Yjs.
"
Class {
	#name : 'YGarbage',
	#superclass : 'YStruct',
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'integration' }
YGarbage >> integrateIn: aTransaction from: offset [

	clock := clock + offset.
	length := length - offset.
	aTransaction store add: self
]

{ #category : 'writing' }
YGarbage >> writeOn: anEncoder from: offset [

	anEncoder
		writeInfo: 0;
		writeLength: length - offset
]
