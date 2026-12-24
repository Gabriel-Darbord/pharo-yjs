"
I hold one ByteArray.
"
Class {
	#name : 'YContentBinary',
	#superclass : 'YContent',
	#instVars : [
		'bytes'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentBinary class >> bytes: aByteArray [

	^ self new setBytes: aByteArray
]

{ #category : 'obfuscating' }
YContentBinary >> obfuscateWith: anObfuscator [

	bytes := ByteArray with: (anObfuscator count bitAnd: 255)
]

{ #category : 'accessing' }
YContentBinary >> ref [

	^ 3
]

{ #category : 'initialization' }
YContentBinary >> setBytes: aByteArray [

	bytes := aByteArray
]

{ #category : 'accessing' }
YContentBinary >> values [

	^ { bytes }
]

{ #category : 'writing' }
YContentBinary >> writeOn: anEncoder from: offset [

	anEncoder writeBytes: bytes
]
