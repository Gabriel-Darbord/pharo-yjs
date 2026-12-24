"
I stand for elements that an update does not hold, between others that it does. A merged update has such gaps when a change in the middle was not there. I never become part of a document.
"
Class {
	#name : 'YSkip',
	#superclass : 'YStruct',
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'integration' }
YSkip >> integrateIn: aTransaction from: offset [

	self shouldNotImplement
]

{ #category : 'testing' }
YSkip >> isSkip [

	^ true
]

{ #category : 'writing' }
YSkip >> writeOn: anEncoder from: offset [
	"Both versions of the format write the length in the same way."

	anEncoder
		writeInfo: 10;
		writeUint: length - offset
]
