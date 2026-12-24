Extension { #name : 'Float' }

{ #category : '*Yjs-Core' }
Float >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitFloat: self
]
