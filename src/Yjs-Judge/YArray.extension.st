Extension { #name : 'YArray' }

{ #category : '*Yjs-Judge' }
YArray >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'array' value: (anEncoder visitArray: self)
]
