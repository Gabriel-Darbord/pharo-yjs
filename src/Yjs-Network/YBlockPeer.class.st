"
I am a peer whose messages a block sends. Ask YPeer for me.
"
Class {
	#name : 'YBlockPeer',
	#superclass : 'YPeer',
	#instVars : [
		'sendBlock'
	],
	#category : 'Yjs-Network-Protocol',
	#package : 'Yjs-Network',
	#tag : 'Protocol'
}

{ #category : 'sending' }
YBlockPeer >> send: aByteArray [

	sendBlock value: aByteArray
]

{ #category : 'accessing' }
YBlockPeer >> sendBlock: aBlock [

	sendBlock := aBlock
]
