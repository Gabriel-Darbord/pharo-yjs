Extension { #name : 'ByteArray' }

{ #category : '*Yjs-Core' }
ByteArray >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitBytes: self
]

{ #category : '*Yjs-Core' }
ByteArray >> asYjsContent [

	^ YContentBinary bytes: self copy
]
