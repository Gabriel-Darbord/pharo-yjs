Extension { #name : 'YDocument' }

{ #category : '*Yjs-Judge' }
YDocument >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'document' value: guid
]
